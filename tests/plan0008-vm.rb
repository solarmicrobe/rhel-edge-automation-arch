# Offline contracts: real Helm and local Git only. No cluster calls or credentials.
init = File.expand_path('../setup/init.rb', __dir__)
eval(File.read(init).split("\nbegin\n", 2).first, TOPLEVEL_BINDING, init)
checks = 0
assert = lambda { |condition, message| raise message unless condition; checks += 1 }
Dir.mktmpdir('rfe-vm-contracts-') do |dir|
  staged = File.join(dir, 'charts')
  FileUtils.cp_r(File.join(ROOT, 'charts'), staged)
  base = read_values(File.join(ROOT, 'docs/plans/evidence/0008-galleon-retained-vm-review-values.yaml'))
  render_vm = lambda { |values| render('image-builder-vm', values, 'rfe', 'image-builder', dir, staged) }
  render_rbac = lambda { |values| render('rbac', values, 'rfe', 'runtime', dir, staged) }
  boot = render_vm.call(base)
  vm = boot.find { |d| d['kind'] == 'VirtualMachine' }
  assert.call(boot.map { |d| d['kind'] }.sort == %w[Service VirtualMachine], 'boot-only emitted a configuration Job')
  volumes = vm.dig('spec','template','spec','volumes')
  assert.call(volumes.none? { |v| v['secret'] || v['serviceAccount'] }, 'boot-only mounted credentials/token')
  disks = vm.dig('spec','template','spec','domain','devices','disks')
  assert.call(disks.map { |d| d['name'] } == volumes.map { |v| v['name'] } && disks.none? { |d| d['serial'] }, 'boot-only credential disk/serial leaked')
  assert.call(!volumes.find { |v| v['cloudInitNoCloud'] }['cloudInitNoCloud']['userData'].include?('bootcmd'), 'boot-only still references credential disks')
  assert.call(render_rbac.call(base).empty?, 'boot-only created unused runtime grants')
  config = {'enabled'=>true, 'exportEntitlements'=>false, 'backoffLimit'=>0, 'restartPolicy'=>'Never', 'sourceRevision'=>'a' * 40,
            'resources'=>{'requests'=>{'cpu'=>'250m','memory'=>'1Gi'},'limits'=>{'cpu'=>'1','memory'=>'2Gi'}},
            'trust'=>{'mode'=>'provided','configMapName'=>'public-trust','configMapKey'=>'ca-bundle.crt'}}
  values = merge(base, {'imageBuilderVM'=>{'configuration'=>config}})
  docs = render_vm.call(values)
  job = docs.find { |d| d['kind'] == 'Job' }
  container = job.dig('spec','template','spec','containers',0)
  script = container['command'].last
  assert.call(job.dig('spec','backoffLimit') == 0 && job.dig('spec','template','spec','restartPolicy') == 'Never', 'retry budget not bounded')
  assert.call(container['resources'] == config['resources'], 'configuration resources not forwarded')
  assert.call(script.include?('image_builder_export_entitlements=false') && script.include?('image_builder_trust_mode=provided'), 'safe guest options not passed')
  assert.call(job.dig('spec','template','spec','volumes').any? { |v| v.dig('configMap','name') == 'public-trust' }, 'public trust mount missing')
  grants = render_rbac.call(values)
  assert.call(grants.map { |d| d['kind'] }.sort == %w[Role RoleBinding ServiceAccount].sort, 'VM-only runtime identity missing')
  rules = grants.find { |d| d['kind'] == 'Role' }['rules']
  assert.call(rules == [{'apiGroups'=>['kubevirt.io'],'resources'=>['virtualmachineinstances'],'verbs'=>['get','list']}], 'VM-only runtime grants are too broad')
  # Exercise the real root-values forwarding and preflight, with cluster tools denied.
  bin = File.join(dir,'bin'); FileUtils.mkdir_p(bin)
  %w[kubectl oc].each do |tool|
    File.write(File.join(bin,tool),"#!/bin/sh\nexit 99\n")
    File.chmod(0755,File.join(bin,tool))
  end
  root_values = merge(values, {'components'=>{'httpd'=>{'mode'=>'disabled'}}})
  input = File.join(dir,'initializer.yaml'); File.write(input,YAML.dump(root_values))
  out, err, status = Open3.capture3({'PATH'=>"#{bin}:#{ENV.fetch('PATH')}"},'/bin/bash',File.join(ROOT,'setup/init.sh'),'--render','--values',input)
  assert.call(status.success?, "VM initializer render failed: #{err}")
  top = YAML.load_stream(out).compact
  child = YAML.safe_load(top.find { |d| d['kind']=='Application' }.dig('spec','source','helm','values'), aliases: true)
  assert.call(child.dig('charts','image-builder-vm','values','imageBuilderVM','configuration') == config, 'initializer lost VM configuration settings')
  runtime_role = top.find { |d| d['kind']=='Role' && d.dig('metadata','name')=='rfe-automation' }
  assert.call(runtime_role && runtime_role['rules']==rules, 'initializer did not create narrow VM-only RBAC')
  external = merge(values, {'permissions'=>{'mode'=>'external'}})
  assert.call(render_rbac.call(external).empty?, 'external runtime permissions were mutated')
  export = render_rbac.call(merge(values, {'imageBuilderVM'=>{'configuration'=>{'exportEntitlements'=>true}}}))
  assert.call(export.find { |d| d['kind'] == 'Role' }['rules'].any? { |r| r['resources'] == ['secrets'] }, 'explicit export lacks Secret permissions')
  reference = render_vm.call(merge(values, {'deployment'=>{'mode'=>'reference-full-stack'}, 'imageBuilderVM'=>{'configuration'=>{'exportEntitlements'=>true}}}))
  assert.call(reference.find { |d| d['kind']=='Job' }.dig('spec','template','spec','containers',0,'command').last.include?('image_builder_export_entitlements=true'), 'reference export option lost')
  [{'enabled'=>'false'}, {'exportEntitlements'=>'true'}, {'sourceRevision'=>'main;echo bad'}, {'trust'=>{'mode'=>'provided','configMapName'=>''}}, {'restartPolicy'=>'Always'}, {'backoffLimit'=>-1}].each do |bad|
    begin
      render_vm.call(merge(values, {'imageBuilderVM'=>{'configuration'=>bad}}))
    rescue RuntimeError => e
      assert.call(e.message.include?('imageBuilderVM.configuration'), 'missing useful validation error')
      next
    end
    raise "invalid VM configuration accepted: #{bad}"
  end
  # Execute the actual rendered checkout commands against a local two-commit repository.
  repo = File.join(dir, 'origin'); FileUtils.mkdir_p(repo)
  run('git','init',repo)
  run('git','-C',repo,'config','user.email','offline-test@example.invalid')
  run('git','-C',repo,'config','user.name','Offline test')
  File.write(File.join(repo,'marker'),'first'); run('git','-C',repo,'add','marker'); run('git','-C',repo,'commit','-m','first')
  first = run('git','-C',repo,'rev-parse','HEAD').strip
  File.write(File.join(repo,'marker'),'second'); run('git','-C',repo,'commit','-am','second')
  env = {'GIT_DIRECTORY'=>File.join(dir,'checkout'),'GIT_URL'=>repo,'GIT_BRANCH'=>'does-not-exist','GIT_REVISION'=>first}
  _, err, status = Open3.capture3(env, '/bin/bash','-c',script.split('ansible-galaxy',2).first)
  assert.call(status.success?, "pinned checkout failed: #{err}")
  assert.call(File.read(File.join(dir,'checkout','marker')) == 'first', 'checkout followed mutable branch instead of pinned commit')
  env['GIT_DIRECTORY'] = File.join(dir,'missing-checkout'); env['GIT_REVISION']='0'*40
  _, _, status = Open3.capture3(env, '/bin/bash','-c',script.split('ansible-galaxy',2).first)
  assert.call(!status.success?, 'missing commit did not fail closed')
end
playbook = YAML.load_file(File.join(ROOT,'ansible/playbooks/configure-image-builder.yaml'))
export = playbook.last['tasks'].find { |t| t['name']=='Configure Build Entitlements for S2I' }
assert.call(export['when'].include?('default(false)') && export['no_log'], 'entitlement export is not explicit and log-protected')
role = YAML.load_file(File.join(ROOT,'ansible/roles/image-builder/tasks/main.yaml'))
assert.call(role.find { |t| t['name']=='Load Legacy Cluster Trust Sources' }['when'] == "image_builder_trust_mode == 'cluster'", 'cluster trust reads are unconditional')
Dir.mktmpdir('rfe-public-trust-') do |dir|
  config = File.join(dir,'ansible.cfg')
  File.write(config,"[defaults]\nlocal_tmp=#{dir}/local\nremote_tmp=#{dir}/remote\n")
  bundle = File.join(dir,'ca-bundle.crt')
  harness = File.join(dir,'trust.yaml')
  File.write(harness,YAML.dump([{'hosts'=>'localhost','gather_facts'=>false,'connection'=>'local',
    'vars'=>{'image_builder_trust_mode'=>'provided','image_builder_trust_bundle_path'=>bundle},
    'tasks'=>role.take_while { |t| t['name'] != 'Build List of Certificates' }}]))
  env = {'ANSIBLE_CONFIG'=>config,'ANSIBLE_LOCAL_TEMP'=>File.join(dir,'local'),'ANSIBLE_REMOTE_TEMP'=>File.join(dir,'remote'),
         'ANSIBLE_ROLES_PATH'=>File.join(ROOT,'ansible','roles')}
  _, err, status = Open3.capture3(env,'ansible-playbook','--syntax-check','-i','localhost,builders,',File.join(ROOT,'ansible/playbooks/configure-image-builder.yaml'))
  assert.call(status.success?, "VM playbook syntax failed: #{err}")
  syntax = File.join(dir,'role-syntax.yaml')
  tasks = [{'ansible.builtin.import_role'=>{'name'=>'image-builder'}}]
  %w[ansible/roles/image-builder/tasks/cluster-trust.yaml ansible/roles/image-builder/tasks/ingress-default-certificate.yaml ansible/roles/openshift-image-builder-imi/tasks/managed.yaml].each do |path|
    tasks << {'ansible.builtin.import_tasks'=>File.join(ROOT,path)}
  end
  File.write(syntax,YAML.dump([{'hosts'=>'localhost','gather_facts'=>false,'tasks'=>tasks}]))
  _, err, status = Open3.capture3(env,'ansible-playbook','--syntax-check','-i','localhost,',syntax)
  assert.call(status.success?, "VM role/task syntax failed: #{err}")
  # This harness exercises input selection/validation only, not certificate parsing or guest changes.
  File.write(bundle,"-----BEGIN CERTIFICATE-----\npublic-test-input\n-----END CERTIFICATE-----\n")
  _, err, status = Open3.capture3(env,'ansible-playbook','-i','localhost,',harness)
  assert.call(status.success?, "provided trust input path failed: #{err}")
  File.write(bundle,"-----BEGIN CERTIFICATE-----\n-----BEGIN PRIVATE KEY-----\nrejected-test-input\n")
  _, _, status = Open3.capture3(env,'ansible-playbook','-i','localhost,',harness)
  assert.call(!status.success?, 'private key material accepted in public trust input')
end
puts "#{checks} VM qualification contracts passed (offline Helm, local Git, playbook structure)"
