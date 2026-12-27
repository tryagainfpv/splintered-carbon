# the two helicopters that circle the airstrip, taken out of the picture and stood upright again
import numpy as np,math
def rot(x,y,z):
    cx,sx,cy,sy,cz,sz=math.cos(x),math.sin(x),math.cos(y),math.sin(y),math.cos(z),math.sin(z);return np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]])@np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]])@np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]])
SPEC=(('gunship',(60,27,-4),(75,40,15),74,-6,0,0,.21,1,33),('lifter',(-50,24,95),(-22,56,117),112,10,10,2,.115,-1,44))
def take(X):
    c=X.mean(1)
    for n,lo,hi,R0,cx,cz,a0,w,d,y in SPEC:
        t=.44;m=((c>lo)&(c<hi)).all(1);A=a0+t*w*d;R=R0+math.sin(t*.13+a0)*9;P=np.array([cx+math.cos(A)*R,y+math.sin(t*.31+a0)*3,cz+math.sin(A)*R*.86]);yaw=math.atan2(-math.sin(A)*d,math.cos(A)*.86*d);yield n,m,(X[m]-P)@rot(.13+math.sin(t*.7)*.02,yaw,d*.17+math.sin(t*.9+a0)*.03)
