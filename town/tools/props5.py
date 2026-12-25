from bake import *
C=GL(F+'city_props_collection_volume_2.glb');S_=GL(F+'street_asset_pack.glb');V=GL(F+'generic_civil_service_vehicles_pack.glb');K=dict(mind=(0,.12),rat=(.35,),err=(.02,),far=False)
def p(n,g,key,near,scale=1.,yaw=0,**k):
    kk=dict(K);kk.update(k);bake(n,g,near,scale,yaw,want=(lambda q,key=key:any(('/'+a+'/') in q+'/' for a in key)) if key else None,**kk)
for n,k,t,y in [('busstop','bus_stop',1800,43),('pbench','bench_single',900,-25),('pbench2','bench_double',1000,-27),('hyd2','utility',400,0),('pot','planter_pot',500,0),('pot2','planter',160,0),('bin','trash',400,0),('info','information',800,0),('xlamp','crosswalk_lamp',500,0),('psign','public_parking',98,0),('board','directory',300,0),('bed','landscape_bed',420,0),('wbench','bench',288,0),('clock','clock',1300,0),('lamp_a','lamp0',700,0),('lamp_b','light',390,0),('mh','manhole_cover0',60,0)]:p(n,C,[k],t,1.,y)
for n,k,t in [('barr','red_barrier',500),('mbar','metal_barrier1',700),('cone','Cone',350),('s_warn','warning',300),('s_give','give_way',300),('s_stop','stop',300),('s_nop','no_waiting',400),('drum','Barrel',500),('bag','trashbag',400),('box2','Cube.001',200)]:p(n,S_,[k],t,.52)
U=1.
for n,k,y in [('v_bus','citybus',0),('v_garb','garbage_truck',0),('v_school','school_bus',0),('v_taxi','taxi',180),('v_tow','towtruck',180),('v_van','postvan',180)]:
    p(n,V,[k],5200,1.,('auto',y),skip=['decal','Decal'],glass=['glass'],mind=(0,.25),rat=(.3,),err=(.04,),far=False)
P1=lambda q:True
p('play_a',GL(F+'playground (1).glb'),None,9000,.001,mind=(0,.3),rat=(.35,),far=True);p('play_b',GL(F+'playground.glb'),None,5500,.0012,mind=(0,.3),rat=(.35,),skip=[],far=True)
p('fount',GL(F+'fountain.glb'),None,7000,1.5,big=True,rat=(.25,),err=(.03,))
p('tuk',GL(F+'tuk_tuk_rikshaw.glb'),None,7000,1.05,glass=['Glass','glass'],rat=(.3,),big=False)
p('boat',GL(F+'motor_boat.glb'),None,7000,.2,-90,rat=(.3,));p('yacht',GL(F+'yacht_ii.glb'),None,16000,.34,rat=(.35,),mind=(0,.5),err=(.1,),far=True,col=6500)
# درج السفينة: ميل أملس فوگ الدرجات حتى يصعد عليه
o_,n_=KIT['yacht']['col'];X_=np.frombuffer(bytes(blob),'<f4',n_*3,o_).reshape(-1,3);r_=np.array([[1.10,3.72,-14.98],[2.08,3.72,-14.98],[2.08,6.86,-11.84],[1.10,6.86,-11.84]]);X_=np.vstack([X_,r_[[0,2,1]],r_[[0,3,2]]]).astype('<f4');KIT['yacht']['col']=[len(blob),len(X_)];blob.extend(X_.tobytes())
p('bike',GL(F+'classic_bicycle__lowpoly__game_ready.glb'),None,5200,.29,rat=(.3,),mind=(0,.15))
p('wreck',GL('/mnt/user-data/uploads/73fee1cc-dirty_lada_lowpoly_from_scan.glb'),None,4200,.0188,big=True,rat=(.3,))
p('crate2',GL(F+'low-poly_fruit_box_assets.glb'),None,900,1.)
PHG=lambda n:GL(F+f'x_{n}_1k.gltf/{n}_1k.gltf')
p('coffee',PHG('CoffeeCart_01'),None,5000);p('boulder',PHG('boulder_01'),None,900,1.,rat=(.3,),err=(.06,));p('covered',PHG('covered_car'),None,3500);p('barrc',PHG('concrete_road_barrier'),None,700)
p('gate',PHG('large_iron_gate'),None,3500);p('phone',PHG('korean_public_payphone_01'),None,2500);p('ptable',PHG('outdoor_table_chair_set_01'),None,2600);p('pbox',PHG('power_box_01'),None,700);p('ubox',PHG('utility_box_02'),None,500);p('planter',PHG('planter_box_01'),None,700)
p('pier',PHG('modular_wooden_pier'),None,9000,1.,mind=(0,.3),far=False);p('cliff',PHG('namaqualand_cliff_02'),None,2600,1.,rat=(.3,),err=(.2,),far=False)
if __name__=='__main__':
    I=[];L=[]
    for n in KIT:
        if not n.startswith(('v_','play_b','boat','yacht','bike','tuk')) or n.endswith('_far'):continue
        I.append(draw(n,0,300,230,20));L.append(n+' %.1f %.1f %.1f'%tuple(KIT[n]['z']))
    sheet(I,8,'/tmp/p.jpg',L)
