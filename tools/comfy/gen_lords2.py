import sys,zlib; sys.path[:0]=['tools/comfy','tools']
import sdxl, gen_foes2 as G
NO=G.NO+", landscape, scenery, architecture, door, gate, arch, pillar, ruins, rocks on the ground, fire on the ground, trees in the background, dark background, pedestal, base"
F=dict(G.BOSS)
F["bell_tyrant"]=G.LORD.format("bronze armoured giant warrior")+"(his head is a big bronze church bell with two glowing green eye holes and jagged teeth along the rim:1.4), thick neck, broad bronze chest armour with green patina, big bronze shoulder plates, chains with small bells round the waist, long strong arms, huge bronze gauntlets, bronze armoured legs and boots"
F["thorn_abbess"]=G.LORD.format("iron clad undead abbess")+"(tall blank iron mask weeping black oil under a pointed black nun veil with a halo of long iron thorns:1.5), full rusted iron plate armour covered with long spikes, dark crimson cloth panels, rosary of small skulls, long thin iron claws, iron plated legs"
F["forge_titan"]=F["forge_titan"].replace("smoke stacks on the back, ","")
F["ossuary_giant"]=G.LORD.format("bone golem giant")+"(massive broad body built from hundreds of pale human skulls and thick bones packed tight like armour:1.5), one big horned beast skull as the head with amber glowing eyes, chest plate of skulls, shoulders of piled skulls, thick arms of bundled bones, enormous bone fists, thick bone legs and feet"; NO+=", fire, flames, thin limbs, burning head"
F["eclipse_oracle"]=G.LORD.format("eclipse oracle priest")+"(a black sun disc with a burning golden corona standing behind the head:1.5), smooth black stone mask with one vertical glowing golden eye, deep blue and gold layered armour robes open at the legs, heavy golden collar with moon phases, golden gauntlets, armoured boots"
for t in (1,2):
    for n in sys.argv[1:]:
        sdxl.t2i(f"tools/_gen/foes2/{n}_{t}.png","(isolated on a plain light grey studio background, empty clean floor:1.4), "+F[n]+G.TAIL,seed=5100+zlib.crc32(n.encode())%9000+t*977,w=1024,h=1024,neg=NO,style=""); print(n,t,flush=True)
print("second takes painted")
