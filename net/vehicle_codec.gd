## Position and drivetrain for visual replicas only. The driver's own data
## always stays in the original Float32 representation for reconciliation.
extends RefCounted
const BYTES:=100
const FIELDS:=64
const REMOTE_LIMIT:=10

static func encode(v:PackedFloat32Array)->PackedByteArray:
	var b:=PackedByteArray()
	if v.size()!=FIELDS:return b
	b.resize(BYTES)
	b.encode_u32(0,int(v[0]))
	b.encode_s16(4,clampi(roundi(v[1]*64.),-32768,32767))
	b.encode_s16(6,clampi(roundi(v[2]*256.),-32768,32767))
	b.encode_s16(8,clampi(roundi(v[3]*64.),-32768,32767))
	for i in 4:b.encode_s16(10+i*2,clampi(roundi(v[i+4]*32767.),-32767,32767))
	for i in 6:b.encode_half(18+i*2,v[i+8])
	var flags:=(clampi(int(v[14]),-1,6)+1)|(int(v[18]>.5)<<3)|((clampi(int(v[21]),-1,1)+1)<<4)
	b.encode_u8(30,flags)
	b.encode_u16(31,clampi(roundi(v[15]),0,65535))
	b.encode_half(33,v[16])
	b.encode_u8(35,clampi(roundi(v[17]*255),0,255))
	b.encode_half(36,v[19])
	b.encode_u16(38,clampi(roundi(v[20]),0,65535))
	for i in 3:b.encode_u8(40+i,clampi(roundi(v[22+i]*255.),0,255))
	b.encode_u16(43,clampi(roundi(v[25]*65535.),0,65535))
	for i in 5:b.encode_u8(45+i,clampi(roundi(v[26+i]*255.),0,255))
	b.encode_half(50,v[31])
	for w in 4:
		var j:=32+8*w
		var p:=52+12*w
		b.encode_u8(p,clampi(roundi(v[j]*1000.),0,255))
		b.encode_half(p+1,v[j+1])
		b.encode_u16(p+3,clampi(roundi(v[j+2]*10000.),0,65535))
		b.encode_s8(p+5,clampi(roundi(v[j+3]*100.),-127,127))
		b.encode_s8(p+6,clampi(roundi(v[j+4]*16.),-127,127))
		b.encode_s8(p+7,clampi(roundi(v[j+5]*80.),-127,127))
		b.encode_u16(p+8,clampi(roundi(v[j+6]*65535.),0,65535))
		b.encode_s16(p+10,clampi(roundi(v[j+7]*32767.),-32767,32767))
	return b

static func decode(own:PackedFloat32Array,b:PackedByteArray)->PackedFloat32Array:
	if (not own.is_empty() and own.size()!=FIELDS) or b.size()%BYTES or b.size()>REMOTE_LIMIT*BYTES:
		return PackedFloat32Array()
	var v:=own.duplicate()
	v.resize(own.size()+b.size()/BYTES*FIELDS)
	var k:=own.size()
	for offset in range(0,b.size(),BYTES):
		v[k]=b.decode_u32(offset)
		v[k+1]=b.decode_s16(offset+4)/64.
		v[k+2]=b.decode_s16(offset+6)/256.
		v[k+3]=b.decode_s16(offset+8)/64.
		for i in 4:v[k+4+i]=b.decode_s16(offset+10+2*i)/32767.
		for i in 6:v[k+8+i]=b.decode_half(offset+18+2*i)
		var flags:=b.decode_u8(offset+30)
		v[k+14]=(flags&7)-1
		v[k+15]=b.decode_u16(offset+31)
		v[k+16]=b.decode_half(offset+33)
		v[k+17]=b.decode_u8(offset+35)/255.
		v[k+18]=(flags>>3)&1
		v[k+19]=b.decode_half(offset+36)
		v[k+20]=b.decode_u16(offset+38)
		v[k+21]=((flags>>4)&3)-1
		for i in 3:v[k+22+i]=b.decode_u8(offset+40+i)/255.
		v[k+25]=b.decode_u16(offset+43)/65535.
		for i in 5:v[k+26+i]=b.decode_u8(offset+45+i)/255.
		v[k+31]=b.decode_half(offset+50)
		for w in 4:
			var j:=k+32+8*w
			var p:=offset+52+12*w
			v[j]=b.decode_u8(p)*.001
			v[j+1]=b.decode_half(p+1)
			v[j+2]=b.decode_u16(p+3)*.0001
			v[j+3]=b.decode_s8(p+5)*.01
			v[j+4]=b.decode_s8(p+6)/16.
			v[j+5]=b.decode_s8(p+7)/80.
			v[j+6]=b.decode_u16(p+8)/65535.
			v[j+7]=b.decode_s16(p+10)/32767.
		k+=FIELDS
	return v
