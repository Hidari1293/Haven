"""Window cafe millwork. Executed by lounge_study.py --cafe."""
for key,h in dict(Panel='73442f',Rib='895638',Recess='54301f',Marble='c6ac8b',Bronze='b88648',
                  Bean='38251c',Sage='798368',Glass='49352a',Malt='c79a63',Paper='ffdc96').items():
    mat=bpy.data.materials.new(key)
    mat.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(h))+(1,)
    shader=mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=mat.diffuse_color
    shader.inputs['Roughness'].default_value=.32 if key in ('Bronze','Glass','Marble') else .65
    palette[key]=mat

def slab(name,center,dims,material,bevel=.004,angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=center,rotation=(0,0,angle))
    ob=bpy.context.object
    ob.name=name
    ob.dimensions=dims
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    ob.data.materials.append(palette[material])
    if bevel:
        mod=ob.modifiers.new('Edge','BEVEL')
        mod.width=bevel
        mod.segments=3

# Recessed wall niche and fluted jambs. Bottom of coffee equipment is 870 mm.
slab('Backing',(7.215,1.055,1.62),(.06,3.04,3.24),'Panel')
for j in range(89):
    y=-.44+j*.034
    slab('Reed',(7.168,y,1.62),(.036,.024,3.24),'Rib' if j%4 else 'Panel',.004)
for y in [-.37,2.48]:
    slab('Jamb',(7.025,y,1.62),(.342,.163,3.24),'Panel',.033)
    for i in range(5):
        slab('Reed',(6.85,y+(i-2)*.031,1.62),(.03,.021,3.24),'Rib')
slab('Head',(7.02,1.055,3.025),(.34,2.83,.44),'Panel')
for side in [-1,1]:
    # Tangent quadrant blending the upright into the soffit
    rows=[]
    for i in range(41):
        a=pi*i/80
        y=1.055+side*(1.039+.306*cos(a))
        z=2.499+.306*sin(a)
        rows.append([(6.85,y,z),(7.18,y,z),(7.18,y,2.82),(6.85,y,2.82)])
    obj=surface('Arch',rows,'Panel')
    if side<0: obj.data.flip_normals()
for z in [1.58,2.115]:
    slab('Shelf',(6.997,1.055,z),(.365,2.71,.05),'Walnut',.012)
    slab('Inlay',(6.81,1.055,z-.009),(.008,2.67,.004),'Bronze')
    slab('Strip',(6.878,1.055,z-.027),(.018,2.59,.006),'Light')
slab('Cabinet',(6.955,1.261,.46),(.54,2.516,.776),'Panel')
slab('Toe kick',(7.0,1.26,.044),(.46,2.51,.088),'Recess')
for i in range(78):
    slab('Tambour',(6.672,.018+i*.032,.449),(.029,.023,.75),'Rib',.004)
for i in range(1,5):
    slab('Joint',(6.655,.495*i,.449),(.007,.006,.747),'Recess',.001)
slab('Stone',(6.931,1.25,.847),(.616,2.546,.046),'Marble',.012)
# The stone meets a continuous bullnose oak return. Sweep from the espresso wall to the open book end.
def path(t):
    a=min(t,1)*pi/2
    return V((6.19+.739*cos(a)-max(0,t-1)*1.67,-.739*sin(a),0)),V((cos(a),-sin(a),0))
def sweep(name,profile,mat,end=2):
    rows=[]
    for j in range(83):
        t=min(1,j/80) if j<=80 else 1+(end-1)*(j-80)/2
        if end==1 and j>80: break
        p,n=path(t)
        rows.append([p+n*r+V((0,0,z)) for r,z in profile])
    obj=surface(name,rows,mat)
    obj.data.flip_normals()
    return obj
sweep('Curved countertop',[(-.31,.818),(-.31,.858),(-.3,.87),(.288,.87),(.305,.86),(.305,.819),(.296,.81),(-.30,.81)],'Oak')
sweep('Bend',[(-.254,.052),(-.254,.818),(.267,.818),(.267,.052)],'Panel',1)
for i in range(50):
    t=(i+.5)/50
    p,n=path(t)
    slab('Curved rib',p+n*.274+V((0,0,.438)),(.026,.023,.753),'Rib',.004,-t*pi/2)
slab('Rear panel',(5.35,-.49,.434),(1.69,.045,.79),'Panel')
for z in [.065,.428,.79]:
    slab('Open shelf',(5.34,-.746,z),(1.72,.536,.043),'Walnut',.009)
for x in [4.52,5.01,5.83,6.18]:
    slab('Upright',(x,-.743,.438),(.042,.534,.746),'Panel')
disc('Rounded end',(4.52,-.739,.81),.307,.06,'Oak')
for z in [.043,.406]:
    disc('End shelf',(4.52,-.739,z),.264,.043,'Walnut')
for j in range(7):
    a=j*pi/14
    slab('End fins',(4.52-.242*sin(a),-.739+.242*cos(a),.437),(.024,.028,.751),'Rib',.005,a)
# Pottery, stacked saucers, pour-over grinder with a tapered hopper
def cup(x,y,z,r=.045,c='Cream'):
    lathe('Cup',(x,y,z),[(0,0),(0,r*.69),(.012,r*.89),(.077,r),(.079,r*.93),(.011,r*.78),(.011,0)],c)
    cord('Loop',[(x,y+r*.86+.027*sin(i*pi/24),z+.043+.023*cos(i*pi/24)) for i in range(25)],.0045,c)
    disc('Saucer',(x,y,z),r*1.45,.006,c)
for y in [.22,.48,1.11,1.34,1.59,1.92]:
    cup(6.963,y,1.605,.052,'Wheat' if y<1 else 'Cream')
for y in [.32,.56]:
    cup(6.86,y,.87)
for y in [2.18,2.34]:
    disc('Tin',(6.957,y,.87),.071,.165,'Malt')
    disc('Tin lid',(6.957,y,1.035),.073,.011,'Bronze')
x,y=6.92,.86
disc('Grinder base',(x,y,.87),.125,.036,'Feet')
lathe('Mill',(x,y,.906),[(0,.099),(.177,.078),(.19,.087),(.224,.087),(.23,0)],'Cream')
lathe('Hopper',(x,y,1.136),[(0,.048),(.12,.098),(.164,.098)],'Glass')
disc('Hopper lid',(x,y,1.30),.102,.014,'Bronze')
for i in range(24):
    a=i*pi/12
    soft('Bean',(x+.088*cos(a),y+.088*sin(a),1.264+.011*sin(7*a)),(.022,.019,.029),'Bean',1)
soft('Dial',(6.836,y,1.036),(.037,.065,.065),'Bronze',1)
for j in range(9):
    h=.172+.068*random.random()
    slab('Binding',(6.975,.15+j*.042,2.14+h/2),(.168,.04,h),['Book','Leather','Malt','Sage'][j%4])
    slab('Gilt',(6.89,.15+j*.042,2.19),(.006,.036,.006),'Bronze')
for j in range(17):
    h=.175+.093*random.random()
    slab('Library',(5.052+j*.043,-.893,.45+h/2),(.041,.195,h),['Book','Leather','Malt','Sage'][j%4])
    slab('Gilt',(5.052+j*.043,-.992,.501),(.036,.006,.006),'Bronze')
soft('Basket',(4.771,-.791,.204),(.396,.383,.218),'Basket',.25)
for i in range(14):
    soft('Basket weave',(4.771,-.791,.104+i*.014),(.4,.39,.006),'Walnut',.19)
for y in [.87,1.06]:
    lathe('Pot',(7,y,2.14),[(0,0),(0,.069),(.1,.082),(.127,.064),(.129,.024),(.16,.023)],'Sage')
disc('Lantern foot',(6.99,2.04,2.14),.111,.03,'Walnut')
soft('Washi',(6.99,2.04,2.299),(.259,.261,.272),'Paper',1)
for i in range(11):
    z=(i-5)*.021
    r=.131*(1-(z/.137)**2)**.5
    cord('Silk',[(6.99+r*cos(j*pi/36),2.04+r*sin(j*pi/36),2.299+z) for j in range(73)],.00091,'Flax')
# Pour-over kettle with bent spout and wood grip
x,y=6.91,1.913
lathe('Kettle',(x,y,.87),[(0,0),(.004,.082),(.018,.101),(.115,.083),(.14,.068),(.14,0)],'Malt')
disc('Lid',(x,y,1.01),.072,.008,'Bronze')
disc('Knob',(x,y,1.018),.021,.021,'Feet')
cord('Spout',[(x,y+.075,.90),(x,y+.112,.912),(x,y+.127,.955),(x,y+.15,1.016),(x,y+.186,1.041)],.009,'Bronze')
cord('Grip',[(x,y-.07,.99),(x,y-.117,1.011),(x,y-.143,1.0),(x,y-.14,.948),(x,y-.081,.904)],.013,'Feet')
# Landscape print with mitred timber trim atop the long shelf.
slab('Frame',(7.089,1.172,2.339),(.033,.363,.389),'Feet')
slab('Mat',(7.07,1.172,2.339),(.009,.339,.359),'Wheat')
slab('Sky',(7.064,1.172,2.34),(.006,.285,.293),'Sage')
soft('Moon',(7.059,1.22,2.396),(.006,.067,.067),'Paper',1)
for i,col in enumerate(['Malt','Panel','Book']):
    rows=[]
    for j in range(51):
        t=j/50
        yy=1.03+.284*t
        z=2.334-.031*i+.022*sin(t*7+i*2)+.011*cos(t*4-i)
        rows.append([(7.058-i*.002,yy,2.194),(7.058-i*.002,yy,z)])
    surface('Hills',rows,col,False)
# Thin reveals and bronze finger pulls
for y in [.425,.57,1.40,1.57,2.22]:
    slab('Pull',(6.637,y,.715),(.026,.014,.164),'Bronze',.006)
for i in range(3):
    slab('Book',(4.533,-.742,.475+.041*i),(.213,.153,.039),['Leather','Book','Sage'][i],.006,.04*i)
