## A player fits in 12 bytes. 100 within the same cell fit one ENet datagram.
## Coordinates in the city have 1/64 metre horizontal and 1/256 m vertical
## precision. This representation is never used for authoritative physics.
extends RefCounted
const SIZE:=12
static func encode(id:int,p:Vector3,yaw:float,speed:float,base:int,flags:int,revision:int)->PackedByteArray:
	var buf:=PackedByteArray()
	buf.resize(SIZE)
	buf.encode_u32(0,id|((base+1)<<20)|(flags<<22)|((revision&127)<<25))
	buf.encode_s16(4,clampi(roundi(p.x*64.),-32768,32767))
	buf.encode_s16(6,clampi(roundi(p.y*256.),-32768,32767))
	buf.encode_s16(8,clampi(roundi(p.z*64.),-32768,32767))
	buf.encode_s8(10,clampi(roundi(wrapf(yaw,-PI,PI)*127./PI),-127,127))
	buf.encode_u8(11,clampi(roundi(speed*8.),0,255))
	return buf

static func decode(buf:PackedByteArray)->PackedFloat32Array:
	var out:=PackedFloat32Array()
	if buf.size()%SIZE or buf.size()>1200:return out
	out.resize(buf.size()/SIZE*9)
	var j:=0
	for i in range(0,buf.size(),SIZE):
		var data:=buf.decode_u32(i)
		out[j]=data&1048575
		out[j+1]=buf.decode_s16(i+4)/64.
		out[j+2]=buf.decode_s16(i+6)/256.
		out[j+3]=buf.decode_s16(i+8)/64.
		out[j+4]=buf.decode_s8(i+10)*PI/127.
		out[j+5]=buf.decode_u8(i+11)/8.
		out[j+6]=((data>>20)&3)-1
		out[j+7]=(data>>22)&7
		out[j+8]=(data>>25)&127
		j+=9
	return out
