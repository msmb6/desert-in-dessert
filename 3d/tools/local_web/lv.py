"""live.py에 명령 보내기: python3 lv.py "click 640 300" "shot a" …  (명령은 live.py 위쪽 설명)"""
import socket,sys; from run import dd_out
s=socket.create_connection(('127.0.0.1',int(open(dd_out('live.port')).read()))); s.settimeout(280); s.sendall((sys.stdin.read() if len(sys.argv)<2 else '\n'.join(sys.argv[1:])).encode()); s.shutdown(socket.SHUT_WR); o=b''
while True:
    d=s.recv(65536)
    if not d: break
    o+=d
print(o.decode())
