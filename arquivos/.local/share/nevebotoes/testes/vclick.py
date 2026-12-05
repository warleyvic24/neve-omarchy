# Mouse virtual (wlr) só no compositor indicado: python vclick.py SOCKET X Y LARG ALT [cliques|hover|drag X2 Y2|right|hold MS|holdoff X2 Y2]
import os, socket, struct, sys, time
sock = socket.socket(socket.AF_UNIX); sock.connect(os.path.join(os.environ['XDG_RUNTIME_DIR'], sys.argv[1]))
def send(obj, op, payload=b''): sock.sendall(struct.pack('<II', obj, ((8+len(payload))<<16)|op)+payload)
u = lambda *a: struct.pack('<%dI'%len(a), *a)
def wstr(s): b=s.encode()+b'\0'; return u(len(b))+b+b'\0'*(-len(b)%4)
send(1,1,u(2)); send(1,0,u(3))
buf=b''; glob={}
done=False
while not done:
    buf+=sock.recv(65536)
    while len(buf)>=8:
        o,w=struct.unpack('<II',buf[:8]); n=w>>16
        if len(buf)<n: break
        body=buf[8:n]; buf=buf[n:]
        if o==2 and w&0xffff==0:
            name,l=struct.unpack('<II',body[:8]); glob[body[8:8+l-1].decode()]=name
        if o==3: done=True
send(2,0,u(glob['zwlr_virtual_pointer_manager_v1'])+wstr('zwlr_virtual_pointer_manager_v1')+u(1,4))
send(4,0,u(0,5))
X,Y,W,H=map(int,sys.argv[2:6]); mode=sys.argv[6]
t=lambda: int(time.monotonic()*1000)&0xffffffff
def move(x,y): send(5,1,u(t(),x,y,W,H)); send(5,4); time.sleep(0.08)
def button(s, qual=0x110): send(5,2,u(t(),qual,s)); send(5,4); time.sleep(0.08)
move(X-3,Y); move(X,Y)
if mode=='drag':
    x2,y2=map(int,sys.argv[7:9]); button(1)
    for i in range(1,11): move(X+(x2-X)*i//10, Y+(y2-Y)*i//10)
    button(0)
elif mode=='right':
    button(1,0x111); button(0,0x111)
elif mode=='hold':
    button(1); time.sleep(int(sys.argv[7])/1000); button(0)
elif mode=='holdoff':  # aperta, sai de cima antes do tempo e espera
    x2,y2=map(int,sys.argv[7:9]); button(1); move(x2,y2); time.sleep(0.7); button(0)
elif mode!='hover':
    for _ in range(int(mode)): button(1); button(0)
time.sleep(0.4)
