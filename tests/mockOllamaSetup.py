# Local-only test fixture. Stop real Ollama before running this file.
# In a separate shell, launch a TG_TEST build with TG_THEMES_LOCALES=1
# and TG_OLLAMA_UI=1, use an empty test config, and pass --check.
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
import json,time,os
class Mock(BaseHTTPRequestHandler):
 def do_GET(self):
  if self.path!='/api/tags': self.send_error(404);return
  models=[{'name':'qwen2.5:0.5b','size':398_000_000}] if self.server.installed else []
  self.ok([{'models':models}])
 def do_POST(self):
  if self.path!='/api/pull': self.send_error(404);return
  data=json.loads(self.rfile.read(int(self.headers['content-length'])))
  if data!={'model':'qwen2.5:0.5b','stream':True,'insecure':False}: self.send_error(400);return
  e=[{'status':'pulling sha256','total':398_000_000,'completed':203_000_000},
     {'status':'verifying sha256 digest'},{'status':'success'}]
  self.ok(e,True)
 def ok(self,data,timed=False):
  out=[(json.dumps(d)+'\n').encode() for d in data]
  self.send_response(200)
  self.send_header('Content-Length',str(sum(map(len,out))))
  self.end_headers()
  for i,s in enumerate(out):
   if timed and i:
    time.sleep((10 if os.environ.get("TG_INSTALL_TRACKER_UI") else 1.35) if i==1 else .55)
    if i==2:self.server.installed=True
   self.wfile.write(s)
   self.wfile.flush()
server=ThreadingHTTPServer(('127.0.0.1',11434),Mock)
server.installed=False
server.serve_forever()
