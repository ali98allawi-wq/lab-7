from bake import *
CV=lambda s:lambda p:s in p
bake('modern','x_modern_house_exterior/scene.gltf',6500,.01,0,base=-262)
bake('hill','x_hillside_retreat__concrete_house_concept/scene.gltf',7500,1.,-90,skip=['Foliage','Plastic__White','Soil','Grass','Asphalt','PEN_','Vinyl','Paint__Gray__090','Powder_Coat__Matt_Applianc','Stainless','Aluminium'],crop=([-2.2,-.2,-13.3],[10.9,6.8,12.5]),base=.35)
bake('mac','x_macchiato_mansion/scene.gltf',8500,1.,0,skip=['Color_E05','Color_F13','palm','bark','Trees','Carpet','Wicker','Charcoal','Beige_2','LightGray','Anodized'],glass=['material_7'])
bake('tropic','x_tropical_modernity_in_philippines/scene.gltf',9000,1.,0,skip=['Foregrou','Water','Metal_C','Aluminum'],drop=lambda q,c:(c[:,0]>23)|(c[:,2]>.5))
bake('gas','small_red_gas_station.glb',15000,1.,-90,skip=['asphalt','Material.004','Material.022','Material.012','Material.003','Material.011','Material.013','Material.010'],emit=['glowin'],glass=['Material.032','walls'],mind=(0,.4),keepmin=.12)
bake('office','london_office_building.glb',7000,1.25,0,skip=['pavement','walls','ground','back_gate','exterior','tree_','barrier','lights','rails','bridge','side_patio','stairs','interior','lower_detail'],crop=([-8.5,.35,-13.8],[13.3,24,.2]),glass=['glass'],gain=1.25)
bake('tower','free_london_skyscraper.glb',11000,1.,0,skip=['Interior','Lobby_Int','Color_Pal','Sidewalk','Blinds','Furniture','Curtains','Lobby_Floor','Railing','Flare','Glass_Generic'],glass=['Glass'],solid=['Building_Facade'],base=-4.2,gain=1.35,mind=(0,.8),err=(.08,))
bake('corp','free__atlanta_corperate_office_building.glb',8000,.5,0,skip=['Cube','Interior','Blinds','Bulb','Billboard','Parralax','Emmisive'],glass=['Glass','Windows'],base=8.1,gain=1.5,mind=(0,.5),rat=(.62,),err=(.08,))
bake('mosque','stylized_mosque.glb',15000,.14,0,big=True,err=(.05,))
import proc
I=[];L=[]
for n in KIT:
    if n.endswith('_far'):continue
    for z,l in((n,0),(n,1),(n+'_far',0)):I.append(draw(z,l));L.append(f'{z} {l}')
sheet(I,6,'/tmp/k.jpg',L)
if __name__=='__main__':save()
