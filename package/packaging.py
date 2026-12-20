"""Bundle the Godot-generated Panot sizes for NSIS and refresh the PE checksum
after Godot has replaced its Windows resource section. Run on unsigned builds."""
import struct
from pathlib import Path
import array
import sys

def windows_package():
    exe = Path("builds/Portable/MARTIN EXPRES.exe")
    with exe.open("r+b") as f:
        assert f.read(2)==b'MZ'
        f.seek(60)
        pe=struct.unpack('<I', f.read(4))[0]
        f.seek(pe)
        assert f.read(6)==b'PE\x00\x00\x64\x86'
        f.seek(pe+24+112+8*4)
        assert f.read(8)==bytes(8), "This build already has a signature"
        checksum_at=pe+24+64
        f.seek(checksum_at)
        f.write(bytes(4))
        f.seek(0)
        data = array.array('H')
        data.fromfile(f,exe.stat().st_size//2)
        if sys.byteorder!='little': data.byteswap()
        checksum=sum(data)
        while checksum >> 16: checksum=(checksum & 65535)+(checksum >> 16)
        f.seek(checksum_at)
        f.write(struct.pack('<I',checksum+exe.stat().st_size))
    resources=Path('devtools/resources/.rsrc/ICON')
    if not resources.is_dir():return
    icons=[(resources/str(i)).read_bytes() for i in range(1,7)]
    offsets=6+len(icons)*16
    with open('package/Panot.ico','wb') as ico:
        ico.write(struct.pack('<HHH',0,1,len(icons)))
        for data in icons:
            w,h=struct.unpack('>II',data[16:24])
            ico.write(struct.pack('<BBBBHHII',w%256,h%256,0,0,1,32,len(data),offsets))
            offsets+=len(data)
        for data in icons: ico.write(data)
if __name__=="__main__": windows_package()
