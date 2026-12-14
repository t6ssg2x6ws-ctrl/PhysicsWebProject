"""Build the selectable Storybook meshes in Blender and export their library.

Run from the project root with Blender in background mode. Variant meshes use
the same coordinate system as kai_storybook_realism_eye_swap.blend.
"""
from math import cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def mat(name, color, roughness=.48, metallic=0):
    result=bpy.data.materials.new(name)
    result.diffuse_color=(*color,1)
    result.use_nodes=True
    bsdf=result.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value=(*color,1)
    bsdf.inputs["Roughness"].default_value=roughness
    bsdf.inputs["Metallic"].default_value=metallic
    return result


hair=mat("Hair | sculpted auburn",(.13,.041,.027),.54)
hair_shadow=mat("Hair | warm shadow",(.075,.022,.014),.60)
hair_glint=mat("Hair | raised strands",(.17,.066,.032),.52)
ink=mat("Accessories | ink frames",(.042,.032,.026),.40,.18)
gold=mat("Accessories | brass",(.66,.35,.095),.35,.66)
silver=mat("Accessories | pewter",(.59,.63,.66),.34,.75)
plum=mat("Accessories | wine frames",(.24,.068,.126),.45,.27)
lens_dark=mat("Accessories | deep smoke lenses",(.058,.043,.053),.27,.26)
lens_brown=mat("Accessories | amber smoke lenses",(.14,.064,.034),.30,.20)
cream=mat("Accessories | daisy petals",(.87,.79,.57),.56)
pink=mat("Accessories | rose velvet",(.62,.13,.23),.73)
sticker_rose=mat("Stickers | berry rose",(.62,.095,.19),.62)
sticker_amber=mat("Stickers | sienna",(.58,.20,.070),.61)
freckle=mat("Stickers | cinnamon",(.24,.081,.038),.72)
moon=mat("Stickers | lilac silver",(.63,.51,.80),.50)
rose=mat("Mouth | muted rosewood",(.22,.058,.049),.67)
wood=[mat("Wands | "+n,c,.50) for n,c in (
    ("Holly",(.16,.074,.034)), ("Vine",(.13,.061,.098)),
    ("Willow",(.42,.221,.082)), ("Hawthorn",(.067,.040,.032)),
)]


def mesh(name,verts,faces,material,smooth=True):
    data=bpy.data.meshes.new(name)
    data.from_pydata(verts,[],faces)
    data.update()
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    data.materials.append(material)
    for poly in data.polygons:
        poly.use_smooth=smooth
    return obj


def sphere(name,where,scale,material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=where)
    obj=bpy.context.object
    obj.name=name
    obj.scale=scale
    obj.data.materials.append(material)
    for poly in obj.data.polygons:
        poly.use_smooth=True
    return obj


def path(name,points,thickness,material,cyclic=False,radii=None):
    data=bpy.data.curves.new(name,"CURVE")
    data.dimensions="3D"
    data.resolution_u=5
    data.bevel_depth=thickness
    data.bevel_resolution=1
    data.use_fill_caps=not cyclic
    spline=data.splines.new("BEZIER")
    spline.bezier_points.add(len(points)-1)
    for i,(point,xyz) in enumerate(zip(spline.bezier_points,points)):
        point.co=xyz
        point.handle_left_type=point.handle_right_type="AUTO"
        if radii:
            point.radius=radii[i]
    spline.use_cyclic_u=cyclic
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    data.materials.append(material)
    return obj


def ribbon(points,widths,material):
    centers=[Vector(p) for p in points]
    verts,faces=[],[]
    steps=(len(centers)-1)*5+1
    for i in range(steps):
        j=min(i//5,len(centers)-2)
        t=(i-j*5)/5
        p0,p1,p2,p3=centers[max(0,j-1)],centers[j],centers[j+1],centers[min(j+2,len(centers)-1)]
        p=.5*(2*p1+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t*t*t)
        tangent=(p2-p1).normalized()
        outward=Vector((p.x,p.y,(p.z-2.24)*.48))
        across=tangent.cross(outward).normalized()
        if across.length<.05:
            across=tangent.cross(Vector((0,-1,0))).normalized()
        depth=across.cross(tangent).normalized()
        radius=widths[j]*(1-t)+widths[j+1]*t
        for col in range(10):
            a=tau*col/10
            verts.append(tuple(p+radius*(across*cos(a)+depth*sin(a)*.50)))
    for row in range(steps-1):
        for i in range(10):
            j=(i+1)%10
            faces.append((row*10+i,row*10+j,(row+1)*10+j,(row+1)*10+i))
    return mesh("Tapered hair lock",verts,faces,material)


def hairline(a,end):
    return end-.92*max(0,cos(a))**1.45


def skull(a,t,offset=0):
    return ((.469+offset)*sin(t)*sin(a),.030-(.400+offset)*sin(t)*cos(a),
            2.284+(.459+offset)*cos(t))


def hairstyle(length,sweep,fringe,shape):
    verts,faces,parts=[],[],[]
    cap_end=1.90+.14*min(length,1)
    for row in range(21):
        for col in range(54):
            a=tau*col/54
            verts.append(skull(a,.006+(hairline(a,cap_end)-.006)*row/20,.019))
    for row in range(20):
        for i in range(54):
            j=(i+1)%54
            faces.append((row*54+i,(row+1)*54+i,(row+1)*54+j,row*54+j))
    parts.append(mesh("Scalp volume",verts,faces,hair_shadow))
    for i in range(31):
        a=tau*i/31
        front=max(0,cos(a))
        delta=.10*sin(i*2.07)+.055*cos(i*1.30)
        end=hairline(a,1.94+.16*min(1,length))+.15+delta
        if fringe=="center":
            end-=.23*front*exp_negative(sin(a)*4)
        if fringe=="spikes":
            end+=.25*front*abs(sin(i*1.70))
        pts=[skull(a+sweep*(1-t)*(.6+.4*sin(pi*t)),.20+(end-.20)*t,.025+.012*sin(pi*t))
             for t in (0,.23,.48,.72,1)]
        if length>.35 and front<.44:
            x,y,z=pts[-1]
            hang=.28*length*(min(1,(.44-front)*2.25))
            pts.extend([(x*1.02,y+.024,z-hang*.49),(x*.91,y-.016,z-hang)])
            taper=(.012,.037,.043,.054,.046,.037,.004)
        else:
            taper=(.010,.039,.045,.052,.003)
        style=hair_glint if i%8==5 else hair if i%3 else hair_shadow
        parts.append(ribbon(pts,taper,style))
    for side in (-1,1):
        if shape=="waves":
            for i in range(3):
                a=side*(1.17+i*.23)
                pts=[skull(a,.86,.027),skull(a,1.32,.060),skull(a,1.77,.069),
                     (side*(.437+i*.026),-.218+i*.105,2.07),(side*(.399+i*.031),-.191+i*.082,1.82-length*.11),
                     (side*(.441+i*.019),-.22+i*.066,1.79-length*.12)]
                parts.append(ribbon(pts,(.011,.045,.061,.058,.040,.003),hair))
        if shape=="pigtails":
            x=side*.444
            for i in range(4):
                z=2.35-i*.035
                pts=[(x,.091+i*.026,z),(x*1.22,.130+i*.025,z-.28),(x*1.13,.124+i*.024,z-.47),
                    (x*.97,.071+i*.034,z-.69),(x*1.02,.059+i*.034,z-.78)]
                parts.append(ribbon(pts,(.022,.079,.074,.054,.005),hair if i%2 else hair_glint))
        if shape=="curls":
            for i in range(10):
                az=side*(.84+i*.233)
                x,y,z=skull(az,1.77,.052)
                for j in range(2):
                    z0=z+.17*j
                    points=[(x+.057*cos(i+t*3.4),y+.052*sin(i+t*3.4),z0-.25*t)
                            for t in (0,.2,.4,.6,.8,1)]
                    parts.append(ribbon(points,(.020,.037,.041,.036,.026,.004),hair if i%2 else hair_shadow))
    if shape=="pony":
        for i in range(8):
            dx=(i-3.5)*.027
            pts=[(dx,.209,2.64),(dx*1.2,.440,2.58),(dx*1.4,.562,2.37),
                 (dx*1.27,.510,2.13),(dx,.459,1.85),(dx*.9,.49,1.73)]
            parts.append(ribbon(pts,(.022,.073,.071,.065,.043,.004),hair if i%3 else hair_glint))
    if shape in ("knot","braid"):
        for i in range(13):
            a=tau*i/13
            points=[]
            for t in (0,.22,.44,.66,.85,1):
                theta=a+1.4*t
                if shape=="knot":
                    points.append((.14*cos(theta),.128+.117*sin(theta),2.73+.207*sin(pi*t)))
                else:
                    points.append(skull(theta,.67+.16*sin(6*theta),.035))
            parts.append(ribbon(points,(.006,.032,.038,.042,.026,.004),hair if i%2 else hair_glint))
    return parts


def exp_negative(value):
    return 1/(1+value*value)


def glasses(shape,material,tinted=None):
    parts=[]
    for side in (-1,1):
        center=side*.178
        points=[]
        for i in range(40):
            angle=tau*i/40
            x,y=cos(angle),sin(angle)
            if shape in ("square","soft_square","oversized"):
                n=.31 if shape=="square" else .56
                x=x*(abs(x)+.000001)**(n-1)
                y=y*(abs(y)+.000001)**(n-1)
            elif shape=="cat":
                y=y*.86+.40*max(0,side*x)*(.54+.46*y)
            elif shape=="hex":
                k=(angle+pi/6)%(pi/3)-pi/6
                x*=cos(pi/6)/cos(k)
                y*=cos(pi/6)/cos(k)
            elif shape=="aviator":
                x*=.90+.26*y
            w=.166 if shape=="oversized" else .145
            h=.132 if shape in ("oversized","round") else .095 if shape=="oval" else .116
            points.append((center+w*x,-.462+.22*side*x*w,2.283+h*y))
        parts.append(path("Metal frame",points,.011 if tinted else .007,material,True))
        if tinted:
            parts.append(mesh("Tinted lenses",[(x,y+.003,z) for x,y,z in points],[tuple(range(len(points)))],tinted,False))
        parts.append(path("Temple",[(side*.317,-.431,2.307),(side*.393,-.337,2.322),
                    (side*.456,-.156,2.285),(side*.451,.008,2.220)],.007,material))
    parts.append(path("Bridge",[(-.045,-.490,2.291),(0,-.482,2.308),(.045,-.490,2.291)],.008,material))
    if shape=="aviator":
        parts.append(path("Aviator top bar",[(-.084,-.474,2.378),(0,-.475,2.380),(.084,-.474,2.378)],.0058,material))
    return parts


def emblem(points,where,scale,material):
    x,y,z=where
    return mesh("Raised emblem",[(x+u*scale,y+(u*scale)*.26,z+v*scale) for u,v in points],[tuple(range(len(points)))],material,False)


def star_points():
    return [(cos(pi/2+i*pi/5)*(1 if i%2==0 else .49),sin(pi/2+i*pi/5)*(1 if i%2==0 else .49)) for i in range(10)]


def crescent_points():
    return [(cos(.83+4.62*j/25),sin(.83+4.62*j/25)) for j in range(26)]+[
        (-.40+.98*abs(2*t-1)**1.53,(2*t-1)*.728) for t in (i/20 for i in range(1,20))]


def hair_accessory(name):
    x,y,z=-.337,-.409,2.57
    if name=="bow":
        return [sphere("Bow velvet",(x+s*.056,y,z+s*.013),(.065,.028,.035),pink) for s in (-1,1)]+[
            sphere("Bow knot",(x,y-.028,z),(.026,.020,.028),gold)]
    if name=="star_clip":
        return [path("Clip pin",[(x-.075,y,z-.033),(x+.073,y,z+.025)],.011,plum),
                emblem(star_points(),(x,y-.012,z),.073,gold)]
    if name=="flower":
        return [sphere("Petal",(x+.038*cos(tau*i/6),y,z+.038*sin(tau*i/6)),(.032,.019,.031),cream) for i in range(6)]+[
            sphere("Daisy center",(x,y-.018,z),(.028,.017,.028),gold)]
    points=[(.475*cos(pi*i/30),-.109,2.310+.462*sin(pi*i/30)) for i in range(31)]
    return [path("Velvet headband",points,.025,pink)]


def sticker(name):
    cheek=(.269,-.342,2.116)
    if name=="heart":
        return [emblem([(0,-1),(-.91,.09),(-.83,.67),(-.43,.84),(0,.55),(.43,.84),(.83,.67),(.91,.09)],cheek,.040,sticker_rose)]
    if name=="moon":
        return [emblem(crescent_points(),cheek,.041,moon)]
    if name=="lightning":
        return [emblem([(-.06,1),(.77,1),(.24,.23),(.71,.23),(-.45,-1),(-.20,-.18),(-.67,-.18)],
                       (.106,-.333,2.445),.043,sticker_amber)]
    return [sphere("Freckle",(side*x,y,z),(.008,.003,.007),freckle) for side in (-1,1) for x,y,z in
            ((.150,-.401,2.147),(.181,-.389,2.135),(.213,-.370,2.152),(.237,-.352,2.132))]


def wand(index):
    start=Vector((-.465,-.104,1.023))
    end=Vector((-.808,-.277,.254))
    a=lambda t: start.lerp(end,t)
    parts=[path("Carved wood",[a(t) for t in (0,.17,.41,.70,1)],.026,wood[index],radii=(1,1,.76,.51,.10))]
    if index==1:
        for i in range(4):
            p=a(.22+.09*i)
            parts.append(path("Carved vine",[tuple(p),tuple(p+Vector((-.028,-.013,-.032))),tuple(p+Vector((-.018,0,-.073)))],
                              .009,wood[0],radii=(1,.76,.13)))
    elif index==2:
        parts.append(sphere("Rounded pommel",a(.007),(.031,.031,.035),wood[index]))
    else:
        for t in ((.09,.18) if index==0 else (.10,.14,.18,.225)):
            parts.append(sphere("Metal collar",a(t),(.028,.027,.024),gold if index==0 else silver))
    return parts


def mouth(name):
    def on_face(x, z):
        latitude=(z-2.258)/.474
        circle=sqrt(1-latitude*latitude)
        width=.466*(1+.105*exp(-((latitude+.41)/.32)**2)+.065*exp(-((latitude+.76)/.22)**2))
        front=sqrt(1-(x/(width*circle))**2)
        muzzle=.025*exp(-(x/.16)**2-((z-2.056)/.074)**2)+.024*exp(-(x/.14)**2-((z-1.963)/.057)**2)
        return (x,-.392*circle*front-muzzle*front**4-.006,z)
    if name=="mouth_surprised":
        return [sphere("Soft round mouth",on_face(0,2.056),(.028,.009,.034),rose)]
    if name=="mouth_neutral":
        return [path("Resting mouth",[on_face(x,2.052) for x in (-.055,0,.055)],
                     .006,rose,radii=(.20,1,.20))]
    return [path("Cat smile accent",[on_face(s*x,z) for x,z in ((.062,2.062),(.034,2.032),(0,2.056))],
                 .0065,rose,radii=(.27,1,.64)) for s in (-1,1)]


roots=[]

def save_part(name,parts):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    bpy.ops.object.join()
    part=bpy.context.object
    part.name=name
    roots.append(part)


for name,spec in {
    "hair_boy_short_crop":(.19,.16,"straight",""),
    "hair_boy_tousled_messy":(.32,-.42,"spikes",""),
    "hair_boy_comma_fringe":(.25,.74,"straight",""),
    "hair_boy_spiky_short":(.14,.15,"spikes",""),
    "hair_boy_shaggy_wolf":(.67,.27,"center","waves"),
    "hair_pixie":(.21,-.59,"center",""),
    "hair_topknot":(.16,.20,"center","knot"),
    "hair_girl_parted_waves":(.70,.61,"center","waves"),
    "hair_girl_chin_bob":(.60,-.18,"straight",""),
    "hair_girl_high_ponytail":(.34,.43,"center","pony"),
    "hair_girl_twin_pigtails":(.40,.29,"straight","pigtails"),
    "hair_girl_long_straight":(1.38,.19,"straight",""),
    "hair_crown_braid":(.36,-.24,"center","braid"),
    "hair_curls":(.57,.10,"center","curls"),
}.items():
    save_part(name,hairstyle(*spec))
for name,spec in {
    "glasses_round_potter":("round",ink),
    "glasses_square_shaded":("square",ink),
    "glasses_classic_square":("square",ink,lens_dark),
    "glasses_oval_wire":("oval",gold),
    "glasses_oversized_cozy":("oversized",plum,lens_brown),
    "glasses_tinted_shades":("soft_square",ink,lens_dark),
    "cat_eye":("cat",plum), "hexagon":("hex",gold), "aviator":("aviator",silver),
}.items():
    save_part(name,glasses(*spec))
for name in ("bow","star_clip","flower","headband"):
    save_part(name,hair_accessory(name))
for name in ("heart","lightning","freckles","moon"):
    save_part(name,sticker(name))
for index,name in enumerate(("holly","vine","willow","hawthorn")):
    save_part(name,wand(index))
for name in ("mouth_cat","mouth_neutral","mouth_surprised"):
    save_part(name,mouth(name))

bpy.ops.object.select_all(action="DESELECT")
for root in roots:
    root.select_set(True)
path=Path.cwd()/"assets"/"models"/"character"/"storybook_variants.glb"
bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",use_selection=True)
print("Exported",len(roots),"Blender-modeled character variants.",flush=True)
