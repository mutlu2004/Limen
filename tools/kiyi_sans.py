# Original Kiyi Sans UI outlines. Build with Python 3, fonttools and shapely.
from pathlib import Path
from math import ceil, dist
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.basePen import BasePen
from fontTools.svgLib.path import parse_path
from fontTools.agl import UV2AGL
from shapely.geometry import LineString, Point
from shapely.geometry.polygon import orient
from shapely.ops import unary_union
from shapely.affinity import translate

OUT = Path(__file__).resolve().parents[1] / 'assets/fonts'
# Coordinates are stroke centres. Straight terminals, slightly squared bowls.
class Trace(BasePen):
    def __init__(self):
        super().__init__(None)
        self.lines = []
    def _moveTo(self, pt):
        self.lines.append([pt])
    def _lineTo(self, pt):
        self.lines[-1].append(pt)
    def _qCurveToOne(self, b, c):
        a = self.lines[-1][-1]
        n = max(5, ceil((dist(a,b)+dist(b,c))/24))
        for i in range(1,n+1):
            t = i/n
            self._lineTo(tuple((1-t)**2*x+2*t*(1-t)*y+t*t*z for x,y,z in zip(a,b,c)))
    def _closePath(self):
        self._lineTo(self.lines[-1][0])

def loop(l,b,r,t):
    x,y=(l+r)/2,(t+b)/2
    # Keep a quiet flat portion on each stem.
    h=(t-b)*.12
    return f'M{l} {y+h}Q{l} {t} {x} {t}Q{r} {t} {r} {y+h}V{y-h}Q{r} {b} {x} {b}Q{l} {b} {l} {y-h}Z'

def build(weight,style,thick):
    glyphs={}
    def ink(path,scale=1):
        pen=Trace()
        parse_path(path,pen)
        return unary_union([LineString(pts).buffer(thick*scale/2,cap_style=2,join_style=3)
                            for pts in pen.lines])
    def dot(x,y):
        return Point(x,y).buffer(thick*.63,quad_segs=6)
    def add(char,path,pad=59,advance=0):
        g = ink(path) if isinstance(path,str) else path
        glyphs[char]=(g,pad,advance)
    add('A','M0 6L229 654H256L485 6M80 222H405',27)
    add('B','M0 348H232Q405 348 405 506Q405 654 224 654H0V36H227Q436 36 436 194Q436 348 232 348',72)
    add('C','M442 558Q383 663 236 663Q0 663 0 389V301Q0 27 236 27Q386 27 448 141')
    add('D','M0 654H182Q466 654 466 390V300Q466 36 182 36H0Z',72)
    add('E','M411 654H0V36H422M0 355H359',69)
    add('F','M413 654H0V0M0 351H358',64)
    add('G','M449 556Q388 663 236 663Q0 663 0 389V301Q0 27 240 27Q363 27 450 97V318H237')
    add('H','M0 690V0M448 690V0M0 355H448',79)
    add('I','M0 654H252M126 654V36M0 36H252',48)
    add('J','M0 149Q24 26 170 26Q347 26 347 217V690',48)
    add('K','M0 690V0M446 680L0 238M191 425L466 16',58)
    add('L','M0 690V36H396',61)
    add('M','M0 0V654H21L266 159H277L522 654H543V0',76)
    add('N','M0 0V654H20L426 36H446V690',78)
    add('O',loop(0,27,478,663))
    add('P','M0 0V654H220Q428 654 428 461Q428 265 220 265H0',66)
    add('Q',loop(0,27,478,663)+'M282 191L510 -58',53)
    add('R','M0 0V654H218Q427 654 427 467Q427 282 218 282H0M234 282L458 16',61)
    add('S','M423 559Q366 663 215 663Q12 663 12 505Q12 398 208 354Q439 305 439 184Q439 27 219 27Q56 27 0 150',54)
    add('T','M0 654H509M254 654V0',32)
    add('U','M0 690V254Q0 27 224 27Q448 27 448 254V690',74)
    add('V','M0 678L212 36H245L457 678',28)
    add('W','M0 681L142 36H168L339 550H353L524 36H550L692 681',33)
    add('X','M0 671L449 19M449 671L0 19',36)
    add('Y','M0 672L236 310L472 672M236 310V0',25)
    add('Z','M0 654H441V638L0 52V36H449',52)
    add('a','M21 414Q74 501 202 501Q363 501 363 343V0M360 264H186Q0 264 0 137Q0 27 139 27Q275 27 363 148',51)
    add('b','M0 729V0M0 374Q60 501 190 501Q382 501 382 269V249Q382 27 194 27Q58 27 0 147')
    add('c','M355 416Q311 501 187 501Q0 501 0 285V243Q0 27 187 27Q311 27 360 118',49)
    add('d','M382 729V0M382 374Q322 501 192 501Q0 501 0 269V249Q0 27 188 27Q324 27 382 147')
    add('e','M4 272H372V302Q372 501 192 501Q0 501 0 270Q0 27 210 27Q307 27 365 99',50)
    add('f','M245 690Q219 703 178 703Q75 703 75 570V0M0 482H230',32)
    add('g','M379 528V-5Q379 -176 192 -176Q80 -176 18 -109M379 376Q320 501 188 501Q0 501 0 268Q0 42 186 42Q315 42 379 159')
    add('h','M0 729V0M0 354Q68 501 210 501Q365 501 365 326V0',65)
    add('i',ink('M0 528V0').union(dot(0,678)),72)
    add('ı','M0 528V0',84)
    add('j',ink('M115 528V-36Q115 -179 0 -164').union(dot(115,678)),43)
    add('k','M0 729V0M365 509L0 185M157 324L385 20',53)
    add('l','M0 729V106Q0 33 73 33',64)
    add('m','M0 528V0M0 356Q57 501 169 501Q303 501 303 335V0M303 356Q360 501 472 501Q606 501 606 335V0',64)
    add('n','M0 528V0M0 354Q68 501 210 501Q365 501 365 326V0',65)
    add('o',loop(0,27,393,501),50)
    add('p','M0 528V-197M0 374Q60 501 190 501Q382 501 382 269V249Q382 27 194 27Q58 27 0 147')
    add('q','M382 528V-197M382 374Q322 501 192 501Q0 501 0 269V249Q0 27 188 27Q324 27 382 147')
    add('r','M0 528V0M0 337Q53 505 230 494',51)
    add('s','M326 419Q278 501 164 501Q8 501 8 385Q8 302 160 270Q343 232 343 143Q343 27 168 27Q46 27 0 120',47)
    add('t','M86 663V155Q86 1 241 47M0 482H238',35)
    add('u','M0 528V201Q0 27 155 27Q296 27 365 174M365 528V0',65)
    add('v','M0 515L171 36H198L369 515',26)
    add('w','M0 515L119 36H144L279 419H296L431 36H456L575 515',30)
    add('x','M0 507L361 21M361 507L0 21',32)
    add('y','M0 514L196 37M387 514L178 -38Q122 -192 2 -166',26)
    add('z','M0 482H337V469L0 51V36H350',46)
    # Turkish marks follow their own base centres, without changing advances.
    for char,base in zip('ĞğİŞşÇçÖöÜüÂâÎîÛû','GgISsCcOoUuAaIıUu'):
        shape,pad,adv=glyphs[base]
        l,_,r,_=shape.bounds
        x=(l+r)/2
        y=795 if base.isupper() else 636
        if char in 'Ğğ':
            accent=ink('M-106 63Q-90 -32 0 -32Q90 -32 106 63',.74)
        elif char in 'ŞşÇç':
            y=0
            accent=ink('M0 14L-23 -60Q65 -52 65 -111Q65 -179 -60 -156',.66)
        elif char=='İ':
            accent=dot(0,14)
        elif char in 'ÖöÜü':
            accent=dot(-91,9).union(dot(91,9))
        else:
            accent=ink('M-109 -32L0 58L109 -32',.72)
        add(char,shape.union(translate(accent,x,y)),pad,adv)
    for c,path in enumerate([
        loop(0,27,376,663),
        'M0 525L170 654H186V36M18 36H353',
        'M0 501Q18 663 194 663Q371 663 371 507Q371 426 278 329L0 48V36H390',
        'M0 548Q38 663 193 663Q367 663 367 518Q367 355 174 355H123M174 355Q389 355 389 194Q389 27 190 27Q41 27 0 153',
        'M315 0V654H285L0 225V202H438',
        'M372 654H39L21 355Q99 408 194 408Q388 408 388 218Q388 27 189 27Q51 27 0 142',
        'M370 588Q324 663 211 663Q0 663 0 320V230Q0 27 196 27Q383 27 383 215Q383 402 203 402Q58 402 1 275',
        'M0 654H391V639L107 10',
        loop(22,359,364,663)+loop(0,27,386,359),
        'M13 101Q59 27 172 27Q383 27 383 370V460Q383 663 187 663Q0 663 0 475Q0 288 180 288Q325 288 382 415'
    ]):add(str(c),path,0,606)
    for c,path in {
        '-':'M0 245H264','–':'M0 245H482','—':'M0 245H798','_':'M0 -79H483',
        '+':'M0 290H448M224 514V66','=':'M0 383H449M0 191H449',
        '/':'M0 -61L310 727','\\':'M0 727L310 -61','|':'M0 777V-128',
        '(':'M178 753Q0 578 0 304Q0 30 178 -145',')':'M0 753Q178 578 178 304Q178 30 0 -145',
        '[':'M161 713H0V-101H161',']':'M0 713H161V-101H0',
        '<':'M337 500L0 295L337 90','>':'M0 500L337 295L0 90',
        '*':'M0 632L252 473M252 632L0 473M126 700V409',
        '#':'M0 434H498M0 203H498M214 654L94 0M409 654L289 0',
        '%':loop(0,398,197,663)+loop(391,27,588,292)+'M90 21L500 669',
        '×':'M0 471L326 145M326 471L0 145',
        '₺':'M69 690V38Q410 38 421 372M-46 376L279 489M-46 234L279 347',
        '€':'M476 571Q419 662 285 662Q83 662 83 359Q83 27 285 27Q422 27 484 133M0 415H370M0 267H346',
        "'":'M0 697V488','"':'M0 697V488M161 697V488',
        '‘':'M58 724L0 528','’':'M57 710L0 516','“':'M56 724L0 528M212 724L156 528','”':'M57 710L0 516M213 710L156 516',
        ',':'M55 99L0 -104',
        '&':'M525 11L148 408Q84 475 84 541Q84 663 218 663Q350 663 350 543Q350 455 169 354Q0 263 0 169Q0 27 179 27Q407 27 480 331',
    }.items():add(c,ink(path,.84),60)
    add('.',dot(0,52),77)
    add(':',dot(0,52).union(dot(0,421)),80)
    add(';',dot(44,421).union(glyphs[','][0]),73)
    add('!',dot(0,52).union(ink('M0 201V690')),80)
    add('?',dot(167,52).union(ink('M0 510Q16 663 183 663Q355 663 355 520Q355 444 240 362Q167 313 167 203')),56)
    add('…',unary_union([dot(x,52) for x in [0,246,492]]))
    add('•',Point(0,295).buffer(100))
    add('°',ink(loop(0,449,202,665),.75))
    add('·',dot(0,270))
    # Other scripts and symbols inherit the app fallback family.
    fb=FontBuilder(1000,isTTF=True)
    cmap={32:'space',160:'space'}
    outlines={'space':TTGlyphPen(None).glyph()}
    widths={'space':(282,0)}
    add('\0','M0 0V647H404V0Z')
    for c,(shape,pad,advance) in glyphs.items():
        name=UV2AGL.get(ord(c),f'uni{ord(c):04X}') if c!='\0' else '.notdef'
        if c!='\0':cmap[ord(c)]=name
        l,_,r,_=shape.bounds
        size=advance or round(r-l+pad*2)
        shift=(size-r-l)/2
        p=TTGlyphPen(None)
        for poly in getattr(shape,'geoms',[shape]):
            geo=orient(poly.simplify(.65),sign=-1)
            for ring in [geo.exterior,*geo.interiors]:
                pts=[(round(x+shift),round(y)) for x,y in list(ring.coords)[:-1]]
                p.moveTo(pts[0])
                for pt in pts[1:]:p.lineTo(pt)
                p.closePath()
        outlines[name]=p.glyph()
        widths[name]=(size,round(l+shift))
    fb.setupGlyphOrder(['.notdef']+[n for n in outlines if n!='.notdef'])
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(outlines)
    fb.setupHorizontalMetrics(widths)
    fb.setupHorizontalHeader(ascent=946,descent=-276)
    family='Kiyi Sans'
    fb.setupNameTable(dict(familyName=family,styleName=style,uniqueFontIdentifier='KiyiSans-'+style+'-1',fullName=family+' '+style,psName='KiyiSans-'+style,version='Version 1.0'))
    fb.setupOS2(usWeightClass=weight,sTypoAscender=946,sTypoDescender=-276,usWinAscent=946,usWinDescent=276,sxHeight=528,sCapHeight=690,fsSelection={400:64,700:32}.get(weight,0))
    fb.font['head'].macStyle=int(weight==700)
    fb.setupPost()
    fb.save(OUT/f'KiyiSans-{style}.ttf')

for spec in [(400,'Regular',75),(500,'Medium',86),(600,'SemiBold',99),(700,'Bold',112)]:
    build(*spec)
