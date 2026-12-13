"""Run the real engine suites; never accept Godot exit0 after SCRIPT ERROR."""
from pathlib import Path
import argparse,json,os,re,subprocess,tempfile
p=argparse.ArgumentParser();p.add_argument('--output',type=Path,default=Path('build/test-results'));p.add_argument('--suites',nargs='*');a=p.parse_args();a.output.mkdir(parents=True,exist_ok=True)
suites=a.suites or ['game','adventure','localization','evolution','frontier','motion','encounters','fidelity','agility','runner_ux','boss_hud','aionia','variety','visual_polish','orchard','firearm','charge_roll_ui','unslop_quality','pixel_heroes','boss_story','polish','terrain','campaign','campaign_ui','campaign_manual','campaign_art','campaign_expansion','campaign_expansion_art','campaign_lifecycle','campaign_secret_routes','campaign_directional','campaign_forge','endless_jump_ratios','front_presentation','campaign_presentation','forge_hero_art','forge_visual','armed_muzzles','forge_vehicle_art','vehicle_muzzles','pause_actions','enemy_facing']
results=[]
if not a.suites:
    suites += ['endless_companions','campaign_m1_mechanics','campaign_routes','arcade_roster_ui','m1_hero_art','vehicle_turrets','campaign_assists','held_weapon_art','m1_flock','m1_damage_art','cinematic_heroes','campaign_combat_patch','campaign_rewards_sweep','campaign_effects_art','campaign_rhythm','source_pixels','free_aim','campaign_forge_m1','campaign_enemy_cycles','campaign_selection_flow','campaign_backwalk','campaign_grenade','campaign_new_heroes','campaign_context_actions','frog_tongue_motion','campaign_lives','campaign_ground','campaign_terrain_variety','campaign_ground_shooters','campaign_root_engine_play','campaign_field_ui','campaign_hive_results','campaign_hive_death','campaign_camera','frog_swallow','perf_paths','frame_budget','runs_pack','boot_preloads','audit_0587','campaign_forge_wardens','campaign_story_routes','campaign_forge_relay','campaign_row_sheets','campaign_rank','campaign_progress','campaign_phone_layout','campaign_replay','campaign_feel','campaign_practice','campaign_play_fixes','campaign_host_fixes','campaign_review_fixes','campaign_review4_fixes','campaign_review5_fixes']
    suites.append('campaign_workshop')
    suites.append('mission_art')
    suites.append('deferred_art')
for name in suites:
 env=dict(os.environ);env['XDG_DATA_HOME']=tempfile.mkdtemp(prefix='aion-test-'+name+'-')
 try:
  run=subprocess.run([env.get('GODOT_BIN','godot'),'--headless','--script',f'tests/test_{name}.gd'],env=env,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=240 if name in ['campaign_ui','front_presentation','campaign_presentation'] else 150)
  log=run.stdout;code=run.returncode
 except subprocess.TimeoutExpired as error:
  log=(error.stdout or b'').decode() if isinstance(error.stdout,bytes) else (error.stdout or '');code=124
 (a.output/(name+'.log')).write_text(log)
 lines=re.findall(r'RESULT: (\d+) (.*?), (\d+) failures',log)
 script_error=bool(re.search(r'SCRIPT ERROR:|Parse Error:',log))
 assertion_error=bool(re.search(r'^FAIL:',log,re.M))
 passed=code==0 and bool(lines) and all(int(x[2])==0 for x in lines) and not script_error and not assertion_error
 row={'suite':name,'exit_code':code,'passed':passed,'script_error':script_error,'assertion_error':assertion_error,'checks':sum(int(x[0]) for x in lines),'results':lines};results.append(row)
 print(json.dumps(row),flush=True)
 if not passed:
  # Keep full files as artifacts, and show the actual failing assertions in
  # job logs instead of only a failure count on an ephemeral runner.
  relevant=[line for line in log.splitlines() if re.search(r'^FAIL[: ]|SCRIPT ERROR:|Parse Error:|^ERROR:',line)]
  for line in (relevant or log.splitlines()[-60:])[:100]:print(name+': '+line,flush=True)
(a.output/'source-results.json').write_text(json.dumps(results,indent=2)+'\n')
if not all(x['passed'] for x in results):raise SystemExit(1)
print('ALL SOURCE SUITES PASS:',sum(x['checks'] for x in results),'checks')
