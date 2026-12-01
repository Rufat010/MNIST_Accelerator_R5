#!/usr/bin/env python3
"""Build the editable six-page draft from report_content.json (requires reportlab)."""
import json
from pathlib import Path
from xml.sax.saxutils import escape
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak, Preformatted, Flowable
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.colors import HexColor, black, white
from reportlab.lib.enums import TA_CENTER

ROOT=Path(__file__).resolve().parents[1]
DATA=json.loads((ROOT/'report_content.json').read_text())
styles=getSampleStyleSheet()
styles.add(ParagraphStyle(name='BodyR5',fontName='Helvetica',fontSize=10,leading=13.5,spaceAfter=8,textColor=black))
styles.add(ParagraphStyle(name='TitleR5',fontName='Helvetica-Bold',fontSize=19,leading=23,spaceAfter=14,textColor=black))
styles.add(ParagraphStyle(name='HeadR5',fontName='Helvetica-Bold',fontSize=11,leading=15,spaceBefore=6,spaceAfter=6,textColor=black))
styles.add(ParagraphStyle(name='CellR5',fontName='Helvetica',fontSize=9,leading=11.5,textColor=black))
styles.add(ParagraphStyle(name='CodeR5',fontName='Courier',fontSize=8.7,leading=12,spaceAfter=8,backColor=HexColor('#F2F4F5'),borderPadding=7))

class Diagram(Flowable):
    def __init__(self,kind):
        Flowable.__init__(self)
        self.kind=kind; self.width=500
        self.height={'block':205,'fsm':200,'photos':290}[kind]
    def draw(self):
        c=self.canv
        def box(x,y,w,h,text,fill='#F2F5F7',size=9):
            c.setFillColor(HexColor(fill));c.setStrokeColor(HexColor('#8D9AA5'))
            c.roundRect(x,y,w,h,4,fill=1,stroke=1)
            c.setFillColor(black);c.setFont('Helvetica',size)
            lines=text.split('\n')
            for i,line in enumerate(lines):c.drawCentredString(x+w/2,y+h/2+(len(lines)-1)*5-i*10-3,line)
        def arrow(points,label=None,at=None):
            c.setStrokeColor(HexColor('#44525D'));c.setLineWidth(.8)
            p=c.beginPath();p.moveTo(*points[0])
            for x,y in points[1:]:p.lineTo(x,y)
            c.drawPath(p)
            import math
            x,y=points[-1]; a,b=points[-2];angle=math.atan2(y-b,x-a)
            q=c.beginPath();q.moveTo(x,y)
            q.lineTo(x-5*math.cos(angle-.5),y-5*math.sin(angle-.5))
            q.lineTo(x-5*math.cos(angle+.5),y-5*math.sin(angle+.5));q.close()
            c.setFillColor(HexColor('#44525D'));c.drawPath(q,fill=1)
            if label:
                c.setFillColor(black);c.setFont('Helvetica',8);c.drawString(*at,label)
        if self.kind=='block':
            box(0,155,110,40,'SW0-SW7\nImage ROM 256 x 784')
            box(140,155,135,40,'W1 / W2 and biases\nSynchronous ROMs')
            box(320,155,170,40,'BTNC -> debounce -> pulse\nReset BTND / clock 100 MHz')
            box(150,80,180,50,'processing_elements\nOne neuron, two terms/cycle\nShared accumulator and FSM')
            arrow([(55,155),(55,107),(150,107)])
            arrow([(210,155),(210,130)])
            arrow([(405,155),(405,140),(300,140),(300,130)])
            box(0,0,115,47,'ReLU\nHidden RAM 64 x 16')
            box(185,0,105,47,'Running argmax\n10 signed logits')
            box(355,0,135,47,'Result handler + label\nDigit / valid / match LEDs')
            arrow([(150,88),(55,88),(55,47)],'L1 write',(61,65))
            arrow([(115,24),(135,24),(135,99),(150,99)])
            arrow([(237,80),(237,47)],'L2 valid',(244,59))
            arrow([(290,24),(355,24)])
            arrow([(330,100),(423,100),(423,47)],'done',(431,72))
        elif self.kind=='fsm':
            box(0,150,60,35,'IDLE');box(95,150,92,35,'L1_LOAD');box(225,150,65,35,'L1');box(340,150,105,35,'L1_WRITE')
            arrow([(60,168),(95,168)],'start',(62,179));arrow([(187,168),(225,168)]);arrow([(290,168),(340,168)],'i = 782',(296,179))
            arrow([(250,150),(250,135),(278,135),(278,150)],'i += 2',(267,124))
            arrow([(393,185),(393,198),(141,198),(141,185)])
            c.setFont('Helvetica',8);c.setFillColor(black);c.drawString(192,189,'j < 63: next hidden neuron')
            box(340,65,105,35,'L2_LOAD');box(225,65,65,35,'L2');box(95,65,92,35,'L2_WRITE');box(0,65,60,35,'DONE')
            arrow([(393,150),(393,100)],'j = 63',(400,124))
            arrow([(340,83),(290,83)]);arrow([(225,83),(187,83)],'i = 62',(188,94));arrow([(95,83),(60,83)],'k = 9',(63,94))
            arrow([(250,65),(250,50),(278,50),(278,65)],'i += 2',(267,39))
            arrow([(141,65),(141,13),(393,13),(393,65)],'k < 9: next output neuron',(162,23))
            arrow([(30,100),(30,150)])
        else:
            for y,n in [(195,0),(100,1),(5,2)]:
                c.setFillColor(HexColor('#F7F8F9'));c.setStrokeColor(HexColor('#A4ADB4'))
                c.rect(0,y,500,80,fill=1,stroke=1)
                c.setFont('Helvetica-Bold',10);c.setFillColor(black)
                c.drawString(14,y+52,f'Photo {n+1}   Stored image {n}')
                c.setFont('Helvetica',9)
                c.drawString(14,y+31,'PENDING - insert a real photograph of the programmed ZedBoard')
                c.drawString(14,y+15,'Observed digit, valid LED and match LED: PENDING')

def footer(c,doc):
    c.setFont('Helvetica',8);c.setFillColor(HexColor('#5A636A'))
    c.drawString(56,30,'MNIST classifier | CDA 4253 | Fall 2026')
    c.drawRightString(556,30,str(doc.page))

story=[];md=[]
for pi,page in enumerate(DATA['pages']):
    if pi:story.append(PageBreak())
    story.append(Paragraph(escape(page['title']),styles['TitleR5']))
    md.append('# '+page['title']+'\n')
    for b in page['blocks']:
        t=b['type']
        if t in ('p','h'):
            story.append(Paragraph(escape(b['text']).replace('\n','<br/>'),styles['BodyR5' if t=='p' else 'HeadR5']))
            md.append(('## ' if t=='h' else '')+b['text']+'\n')
        elif t=='code':
            story.append(Preformatted(b['text'],styles['CodeR5']))
            md.append('```text\n'+b['text']+'\n```\n')
        elif t=='diagram':
            story.extend([Diagram(b['kind']),Spacer(1,8)])
            md.append('[Diagram: '+b['kind']+'; generated by scripts/build_report.py]\n')
        elif t=='table':
            rows=[[Paragraph(escape(str(x)),styles['CellR5']) for x in row] for row in [b['headers']]+b['rows']]
            tab=Table(rows,colWidths=b['widths'],repeatRows=1,hAlign='LEFT')
            tab.setStyle(TableStyle([('BACKGROUND',(0,0),(-1,0),HexColor('#E7EDF1')),('GRID',(0,0),(-1,-1),.5,HexColor('#D9D9D9')),('VALIGN',(0,0),(-1,-1),'MIDDLE'),('LEFTPADDING',(0,0),(-1,-1),7),('RIGHTPADDING',(0,0),(-1,-1),7),('TOPPADDING',(0,0),(-1,-1),4),('BOTTOMPADDING',(0,0),(-1,-1),4)]))
            story.extend([tab,Spacer(1,10)])
            md.append('| '+' | '.join(b['headers'])+' |\n| '+' | '.join(['---']*len(b['headers']))+' |\n'+'\n'.join('| '+' | '.join(row)+' |' for row in b['rows'])+'\n')
SimpleDocTemplate(str(ROOT/'report.pdf'),pagesize=(612,792),leftMargin=56,rightMargin=56,topMargin=43,bottomMargin=48,title='MNIST Classifier on the ZedBoard',author='Rufat Gasimzade and partner name pending').build(story,onFirstPage=footer,onLaterPages=footer)
(ROOT/'report_draft.md').write_text('\n'.join(md))
print('Built',ROOT/'report.pdf')
