from math import *
from pathlib import Path
C=(7.1,4.3,-10.9); T=(0,1.34,.4)
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def unit(a):
 n=sqrt(dot(a,a));return tuple(x/n for x in a)
F=unit(sub(T,C)); R=unit(cross((0,1,0),F)); U=cross(F,R)
def p(t):
 v=sub(t,C); d=dot(v,F)
 return (620+1340*dot(v,R)/d,435-1340*dot(v,U)/d)
if __name__=='__main__':
 for pts in [[(-7,0,8),(-7,0,-6),(11,0,8),(-7,6,8),(-7,6,-6)],[(x,1.20,z) for x,z in [(-3.55,-1.7),(-3.55,1.7),(3.55,1.7),(3.55,-1.7),(-2,.35),(.4,-.54),(2.05,.70),(1.6,-1.04)]]]:
  for pos in pts:print(pos,tuple(round(x) for x in p(pos)))
