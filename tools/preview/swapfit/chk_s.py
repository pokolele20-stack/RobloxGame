from swfit import *
def sights(o,n,Po,Pn):
    B=lambda v: mv(o.B,jnp.array(v,float))+o.b
    s=dict(road=B([0,6,-40]),guard=B([0,12,60]),hind=B([0,5,5.5]),rein=B([.4,7,-4])); up=jnp.array([0,1.4,0])
    a=o.mass(Po['mass'])+up*jnp.cos(o.W['pitch']@Po['pitch'])[:,None]; b=n.mass(Pn['mass'])+up*jnp.cos(n.W['pitch']@Pn['pitch'])[:,None]
    return dict(s,mate=b),dict(s,mate=a)
