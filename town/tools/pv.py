import sys;sys.path.insert(0,'/home/claude/c5')
from gl import *
F='/home/claude/in2/flat/'
def view(ps,out,cols=4,yaws=(35,),W=420,H=320,**k):
    I=[];L=[]
    for p in ps:
        g=GL(F+p);q=g.parts(**k);P=np.concatenate([x['p'] for x in q]);s=np.percentile(P,99.9,0)-np.percentile(P,.1,0)
        for y in yaws:I.append(shot(q,lambda x:g.img(x['m']['t']),W,H,y));L.append(f"{p.split('/')[0][:26]} {s[0]:.1f},{s[1]:.1f},{s[2]:.1f}")
    sheet(I,cols,out,L)
if __name__=='__main__':
    view(['x_modern_house_exterior/scene.gltf','x_hillside_retreat__concrete_house_concept/scene.gltf','x_macchiato_mansion/scene.gltf','x_tropical_modernity_in_philippines/scene.gltf','old_residential_building_4k.glb','low_poly_-_soviet__apartment_building_8k.glb','low_poly_-_asian_tower_block.glb','london_office_building.glb','free_london_skyscraper.glb','free__atlanta_corperate_office_building.glb','small_red_gas_station.glb','stylized_mosque.glb'],'/tmp/a.jpg',4,(35,215),360,280)
