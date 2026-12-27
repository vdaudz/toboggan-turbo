"""Montage de la vidéo de présentation (voir tools/video.sh) : cartons, plans, musique."""
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

D, OUT = sys.argv[1], sys.argv[2]
F = 'assets/fonts/Barlow-BlackItalic.ttf'
NAVY, GOLD = '#1d2a3d', '#ffc93c'


def card(name, title, sub, sprites):
    a = Image.new('RGB', (1280, 720), '#f1f1ec')
    if sprites:
        s = Image.open('docs/captures/persos.jpg').convert('RGB')
        a.paste(s.getpixel((800, 8)), (0, 0, 1280, 720))
        for i in range(9):
            c = s.crop((0, i * 320, 320, i * 320 + 320)).resize((250, 250), Image.LANCZOS)
            row, n = (0, i) if i < 5 else (1, i - 5)
            a.paste(c, ((15 if row == 0 else 140) + n * 250, 205 + row * 250))
    d = ImageDraw.Draw(a)
    y = 40 if sprites else 260
    d.text((640, y), title, font=ImageFont.truetype(F, 84), fill='white', stroke_width=9, stroke_fill=NAVY, anchor='mt')
    d.text((640, y + 104), sub, font=ImageFont.truetype(F, 40), fill=GOLD, stroke_width=6, stroke_fill=NAVY, anchor='mt')
    a.save(f'{D}/{name}.png')


card('titre', 'TOBOGGAN TURBO', '9 bolides redessinés, dont 5 nouveaux', True)
inp, flt, segs = [], [], []


def add(args):
    inp.extend(args)
    return sum(1 for x in inp if x == '-i') - 1


def norm(i, tag, trim=''):
    flt.append(f'[{i}:v]{trim}setpts=PTS-STARTPTS,scale=1280:720,fps=30,setsar=1,format=yuv420p[v{tag}]')
    flt.append(f"[{i}:a]{'a' + trim if trim else ''}asetpts=PTS-STARTPTS,aresample=44100,aformat=channel_layouts=stereo[a{tag}]")
    segs.append(f'[v{tag}][a{tag}]')


def still(name, t):
    i = add(['-loop', '1', '-t', str(t), '-i', f'{D}/{name}.png'])
    j = add(['-f', 'lavfi', '-t', str(t), '-i', 'anullsrc=r=44100:cl=stereo'])
    flt.append(f'[{i}:v]scale=1280:720,fps=30,setsar=1,format=yuv420p,setpts=PTS-STARTPTS[v{name}]')
    flt.append(f'[{j}:a]aformat=channel_layouts=stereo[a{name}]')
    segs.append(f'[v{name}][a{name}]')


still('titre', 3)
norm(add(['-i', f'{D}/choix.avi']), 'choix', 'trim=start=0.1,')
for k in range(4, 9):
    for p in 'df':
        norm(add(['-i', f'{D}/{p}{k}.avi']), f'{p}{k}', 'trim=start=0.1,')
q = [add(['-i', f'{D}/d{k}.avi']) for k in range(4)]
flt.append(''.join(f'[{i}:v]' for i in q) + 'xstack=inputs=4:layout=0_0|w0_0|0_h0|w0_h0,scale=1280:720,fps=30,setsar=1,format=yuv420p,setpts=PTS-STARTPTS[vq]')
flt.append(f'[{q[0]}:a]aresample=44100,aformat=channel_layouts=stereo[aq]')
segs.append('[vq][aq]')
norm(add(['-i', f'{D}/course.avi']), 'course', 'trim=start=1.6,')
m = add(['-stream_loop', '-1', '-i', 'assets/audio/reel.ogg'])
flt.append(''.join(segs) + f'concat=n={len(segs)}:v=1:a=1[v][s]')
flt.append(f'[{m}:a]volume=0.3,aresample=44100[m];[s][m]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.9[a]')
subprocess.run(['ffmpeg', '-v', 'error', '-y', *inp, '-filter_complex', ';'.join(flt), '-map', '[v]', '-map', '[a]',
                '-c:v', 'libx264', '-crf', '21', '-preset', 'medium', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '160k',
                '-movflags', '+faststart', OUT], check=True)
print(OUT)
