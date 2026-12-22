# Runs a program on a hidden Windows desktop (card #184), so a capture that needs a
# window never takes the mouse, the keys or the focus of whoever is working:
#   python tools/captura/oculto.py <seconds at most> <log> <Godot.exe> <its arguments...>
# Windows only. Use Godot's plain .exe, not the console one, which starts another.
import ctypes as C, subprocess, sys, msvcrt
from ctypes import wintypes as W
class SI(C.Structure):
    _fields_=[("cb",W.DWORD),("r",W.LPWSTR),("desk",W.LPWSTR),("title",W.LPWSTR)]+[(n,W.DWORD) for n in "x y xs ys xc yc fa fl".split()]+[("sw",W.WORD),("cr",W.WORD),("r2",C.c_void_p),("i",W.HANDLE),("o",W.HANDLE),("e",W.HANDLE)]
class PI(C.Structure): _fields_=[("p",W.HANDLE),("t",W.HANDLE),("pid",W.DWORD),("tid",W.DWORD)]
u=C.WinDLL("user32",use_last_error=True);k=C.WinDLL("kernel32",use_last_error=True)
u.CreateDesktopW.restype=W.HANDLE;u.CreateDesktopW.argtypes=[W.LPCWSTR,C.c_void_p,C.c_void_p,W.DWORD,W.DWORD,C.c_void_p]
d=u.CreateDesktopW("captura",None,None,0,0x10000000,None); assert d,C.get_last_error()
f=open(sys.argv[2],"wb");h=msvcrt.get_osfhandle(f.fileno());import os;os.set_handle_inheritable(h,True)
s=SI();s.cb=C.sizeof(s);s.desk="captura";s.fl=0x100;s.o=h;s.e=h
p=PI();cmd=C.create_unicode_buffer(subprocess.list2cmdline(sys.argv[3:]))
assert k.CreateProcessW(None,cmd,None,None,True,0x08000000,None,None,C.byref(s),C.byref(p)),C.get_last_error()
k.WaitForSingleObject.argtypes=[W.HANDLE,W.DWORD]
if k.WaitForSingleObject(p.p,int(sys.argv[1])*1000): subprocess.run(["taskkill","/T","/F","/PID",str(p.pid)],capture_output=True);print("tempo esgotado")
