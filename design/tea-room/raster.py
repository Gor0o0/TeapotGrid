from PySide6.QtGui import QGuiApplication,QImage,QPainter
from PySide6.QtCore import QRectF
from PySide6.QtSvg import QSvgRenderer
from pathlib import Path
import sys
a=QGuiApplication(sys.argv)
q=QSvgRenderer(sys.argv[1]); assert q.isValid()
img=QImage(1600,1006,QImage.Format_ARGB32_Premultiplied); img.fill(0)
p=QPainter(img);p.setRenderHint(QPainter.Antialiasing);q.render(p,QRectF(0,0,img.width(),img.height()));p.end()
assert img.save(sys.argv[2], 'WEBP',89)
