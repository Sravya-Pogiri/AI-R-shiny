"""Local HTTPS filter: sandboxed apps may reach Google Fonts and nothing else."""
import socket, threading, select
OK={"fonts.googleapis.com:443","fonts.gstatic.com:443"}
def pipe(a,b):
    while True:
        for s in select.select([a,b],[],[],30)[0] or [None]:
            if s is None: return
            d=s.recv(65536)
            if not d: return
            (b if s is a else a).sendall(d)
def handle(c):
    try:
        q=b""
        while b"\r\n\r\n" not in q:
            d=c.recv(4096)
            if not d: return
            q+=d
        m,host=q.split(b" ")[:2]; host=host.decode()
        if m!=b"CONNECT" or host not in OK: c.sendall(b"HTTP/1.1 403 Forbidden\r\n\r\n"); return
        with socket.create_connection((host[:-4],443),15) as u: c.sendall(b"HTTP/1.1 200 OK\r\n\r\n"); pipe(c,u)
    except OSError: pass
    finally: c.close()
def start():
    s=socket.create_server(("127.0.0.1",0))
    def loop():
        while True: threading.Thread(target=handle,args=(s.accept()[0],),daemon=True).start()
    threading.Thread(target=loop,daemon=True).start(); return s.getsockname()[1]
