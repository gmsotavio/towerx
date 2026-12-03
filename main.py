"""
Towerx main script: The heart of the game and more
Copyright (C) 2010  Julian Wienand

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.
 
You should have received a copy of the GNU General Public License
along with this program.  If not, see <http://www.gnu.org/licenses/>
"""
print("")
print("TOWERX ATC GAME")
print('Please report bugs and give feedbacks at https://sourceforge.net/projects/towerx/ or send them to <jwienand@aol.com>.')

import pygame as pg
import os 
from collisiondetection import CollDetec
from namecreator import rname
import random
import sys
import configparser
import time
import importlib.util
import shutil
from progress import TextProgress
from score import score as scoremod
import urllib.request

def drawprogress(ltext, progressi):
	screen.fill(black)
	
	con = pg.font.SysFont("Arial Black", 14) 
	
	cl1 = con.render(ltext, 1, (255, 255, 255)) 
	screen.blit(cl1, (10,10))
	
	con = pg.font.SysFont("Arial Black", 20)
	
	pbc = TextProgress(con, "==================================", (0,0,255), (255,255,255))
	pb = pbc.render(progressi)
	screen.blit(pb, (10,30))
	pg.display.update()
	#time.sleep(1)

starttime = time.time()
print("[Start]")

print("Preparing....")
shutil.copy("towerx.conf", os.path.join("levels", "scripts", "towerx.conf"))


print("Reading towerx configuration...")
cfgg = configparser.ConfigParser()
cfgg.read(os.path.join("towerx.conf"))

version = cfgg.get("config", "version")
print("You're using Version ", version)
fs = int(cfgg.get("config", "fullscreen"))
print("    Fullscreen is set to ", fs)
resx = int(cfgg.get("config", "resx"))
resy = int(cfgg.get("config", "resy"))
print("    Resolution is set to ", resx, "x", resy)

print("Setting up window...")
#VARIABLEN
black = (0,0,0)
pg.init()	
pg.display.set_caption('Towerx loading...') 
sw = resx
sh = resy

screen = pg.display.set_mode((sw, sh))
icon = pg.image.load(os.path.join('images/icon.png'))
pg.display.set_icon(icon)
drawprogress("Creating window...", 10)
if (fs == 1):
	print("Enabling fullscreen...")
	pg.display.set_mode((resx, resy), pg.FULLSCREEN) #fullscreen


spause = True
sx, sy = screen.get_size()

cline1 = ""
cline2 = ""
cline3 = ""
cline4 = ""
cline5 = ""
cline6 = ""
cline7 = ""

print("Preparing aircrafts...")
#variables for aircraft data
drawprogress("Preparing...", 30)
fnumbers = list()
fheadings = list()
fxs = list()
fys = list()
fstates = list()
fnearest = list()
ftags = list()
fan = list()
fselected = list()
fspeed = list()
fspeedf = list()
falt = list()
faltf = list()
sel = int()


print("Preparing mission...")
#MISSION VARIABLES

planes_lost = 0
planes_dead = 0
planes_landed = 0

mission = ""

try:
	level = sys.argv[1]
except IndexError:
	print("I don't know which level you want to play.")
	raise SystemExit
print("Level to load: ", level)
drawprogress("Loading data from level configuration...", 50)

print("Reading data from level configuration...")
#READ FROM LEVEL CONFIG

cfg = configparser.ConfigParser()
cfg.read(os.path.join("levels/" + level + ".cfg"))

drawprogress("Loading data from level configuration...Messages", 54)
textl1 = cfg.get("level", "name")
textl2 = "lost: " + str(planes_lost) + " // dead: " + str(planes_dead) + " // completed: " +  str(planes_landed)
print("Loading messages...")
textl3 = cfg.get("level", "description")
textl4 = cfg.get("messages", "l1")
textl5 = cfg.get("messages", "l2")
textl6 = cfg.get("messages", "l3")
textl7 = cfg.get("messages", "l4")

drawprogress("Loading data from level configuration...Environment", 57)
print("Loading level variables...")
speed = int(float(cfg.get("game", "speed")) * 5) #speed correction
nspeed = speed #variable to save normal speed
nplanes = int(cfg.get("game", "nplanes"))
warndis = int(cfg.get("game", "warndis"))
tact = int(cfg.get("game", "tact"))

drawprogress("Loading data from level configuration...Points", 62)
print("Loading points...")
#SPECIAL POINTS
pointsx = list()
pointsy = list()
pointsdir = list()
pointstag = list()
pointsdis = list()
pointsx = cfg.get("map", "pxco").split(",")
pointsy = cfg.get("map", "pyco").split(",")
pointstag = cfg.get("map", "ptag").split(",")
pointsdir = cfg.get("map", "pdir").split(",")
pointsdis = cfg.get("map", "pdis").split(",")
pointsalt = cfg.get("map", "palt").split(",")


drawprogress("Loading data from level configuration...Maps", 65)
print("Loading maps and images...")
maps = str(cfg.get("game", "map")).split(",")
lastmap = 0
mapstoload = list()
m  = 0
for m in range(len(maps)):
	scaled = pg.transform.scale(pg.image.load(os.path.join("levels",maps[m])), (sw, sh))
	mapstoload.append(scaled)
	
ground = int(cfg.get("map","ground"))

drawprogress("Loading images...", 70)
#aircraft markers
posgreen = pg.image.load(os.path.join('images/posgreen.png'))
posred = pg.image.load(os.path.join('images/posred.png'))
posorange = pg.image.load(os.path.join('images/posorange.png'))
pointimg = pg.image.load(os.path.join('images/point.png'))
deadimg = pg.image.load(os.path.join('images/dead.png'))
barbottomimg = pg.image.load(os.path.join('images/barbottom.png'))

#scale bottom bar
bottombarscaled = pg.transform.scale(barbottomimg, (resx, 30))
bottomimg = bottombarscaled
topbarscaled = pg.transform.scale(barbottomimg, (resx, 50))
topimg = topbarscaled

#passedimgy = 0
print("Loading sound...")
psound = True
drawprogress("Loading Sound...", 80)
#sound
explosion = pg.mixer.Sound(os.path.join("sound/explosion.wav"))
lost = pg.mixer.Sound(os.path.join("sound/lost.wav"))
failed = pg.mixer.Sound(os.path.join("sound/failed.wav"))
passed = pg.mixer.Sound(os.path.join("sound/passed.wav"))
land = pg.mixer.Sound(os.path.join("sound/land.wav"))
start2 = pg.mixer.Sound(os.path.join("sound/start2.wav"))
pg.mixer.music.load(os.path.join("sound/alert.wav"))

print("Loading time management...")

def counter():
	try:
		urllib.request.urlopen("http://julianibus.kilu.de/towerx/count.php?text=" + version + ": " + level, timeout=2)
	except: 
		whatever = 0
	
counter()

drawprogress("Loading time...", 90)
msoundp = 0
alarm = 0

#logpoint 
linterval = int(tact) // 8

logsx1 = list()
logsy1 = list()
logsx2 = list()
logsy2 = list()
logsx3 = list()
#lepository, changing 1 files ogsy3 = list()

stime = int()
stime = 0

calcinterval = int(tact) // 5
gecalced = 0

rcircler = 125
rcircler2 = 125
rcup = True
rcup2 = True

cscroll = 15 #console scroll anim

#level intro anim
l_intro_color = 255
l_intro_wait = 40

score = 0 #score variable


def main():
	global nplanes
	global sel
	global spause
	global stime
	global gecalced
	global linterval
	global speed
	global alarm
	global faltf
	global psound
	
	drawprogress("Creating planes...", 95)
	#pg.init()
	#print "Loading GUI..."
	clock = pg.time.Clock()
	

	#play start sound################################
	#start.play()
	#############################################
	print("Creating planes...")
	createplanes(nplanes)
	print("Resizing maps and points....")
	drawprogress("Almost done...", 100)
	pg.display.set_caption('Towerx') 
	resize()
	
	#playmusic("music/ambience.mp3")
	
	pg.display.flip()
	
	
	running = True
	counter = 0
	print("[Game loaded in ",str(time.time() - starttime)," seconds.]")
	print("Starting mainloop...")
	log("Game started")
	while running:
		if (gecalced == calcinterval): gecalced = 0
		gecalced = gecalced + 1
		
		
		if (mission == "passed"):
			killallplanes()
		elif (mission == "failed"):
			killallplanes()
			
		nplanes = len(fxs)
		
			
		
		#-------------------
		
		counter = counter + 1
		#os.system("clear")
		
		event = pg.event.poll()
		
		keyinput = pg.key.get_pressed()
		
		if (ftags[sel] != "dummy"):
			if keyinput[pg.K_ESCAPE]:
				print("[End]")
				raise SystemExit
			elif keyinput[pg.K_q]:
				print("[End]")
				raise SystemExit
			elif keyinput[pg.K_UP]:
				fheadings[sel] = 1
			elif keyinput[pg.K_RIGHT]:
				fheadings[sel] = 2
			elif keyinput[pg.K_DOWN]:
				fheadings[sel] = 3
			elif keyinput[pg.K_LEFT]:
				fheadings[sel] = 4
			elif keyinput[pg.K_w]:
				fheadings[sel] = 5
			elif keyinput[pg.K_d]:
				fheadings[sel] = 6
			elif keyinput[pg.K_s]:
				fheadings[sel] = 7
			elif keyinput[pg.K_a]:
				fheadings[sel] = 8
			elif keyinput[pg.K_1]:
				fspeedf[sel] = 0.8
			elif keyinput[pg.K_2]:
				fspeedf[sel] = 0.9
			elif keyinput[pg.K_3]:
				fspeedf[sel] = 1
			elif keyinput[pg.K_4]:
				fspeedf[sel] = 1.1
			elif keyinput[pg.K_5]:
				fspeedf[sel] = 1.2			
			elif keyinput[pg.K_6]:
				fspeedf[sel] = 1.3			
			elif keyinput[pg.K_7]:
				fspeedf[sel] = 1.4			
			elif keyinput[pg.K_8]:
				fspeedf[sel] = 1.5
			elif keyinput[pg.K_9]:
				fspeedf[sel] = 1.6
			elif keyinput[pg.K_PLUS]:
				faltf[sel] = int(faltf[sel]) + 50
			elif keyinput[pg.K_MINUS]:
				faltf[sel] = int(faltf[sel]) - 50
			elif keyinput[pg.K_b]:
				time.sleep(0.1)
				start2.play()
				if (spause == False):
					spause = True
					log("Game paused")
					pg.mixer.music.stop()
				elif (spause == True):
					spause = False
					log("Game continued")
				
			elif keyinput[pg.K_F10]:
				speed = nspeed
			elif keyinput[pg.K_F12]:
				speed = speed + 0.5
			elif keyinput[pg.K_F11]:
				speed = speed - 0.5
				if (int(speed) < int(nspeed)): speed = nspeed
			elif keyinput[pg.K_n]: #sound option
				if (psound == True):
					psound = False
					soundoff()
					log("Sound off")
				elif (psound == False):
					psound = True
					soundon()
					log("Sound on")
												
		if keyinput[pg.K_r]:
			restart_program()
		elif event.type == pg.QUIT:
			running = False
		elif event.type == pg.MOUSEMOTION:
			i1 = 0
			for i1 in range(len(fselected)):
				fselected[i1] = "f" #alle zuruecksetzen
				
			nearest = int()
			tmpn = 1000
			for i in range(nplanes): #naehestes flugzeug suchen
				cd = CollDetec()
				mx, my = pg.mouse.get_pos()
				
				dist = cd.getdistance(mx,my,fxs[i],fys[i])
				if (dist < tmpn):
					if (fstates[i] != "dead"):
						tmpn = dist
						nearest = i
						fan[i] = i
						
			fselected[nearest] = "t"
			sel = nearest

		#HEART OF THE GAME============================
		screen.fill(black)
		
		#zeit = float(counter) * speed
		#print zeit

		#screen.blit(background, backgroundRect)
		if (spause == False):
			stime = int(stime) + 1 #time update
			adjust()
			checkcollision()
			checklost()
			checkpoints()
			checkalarm()
			checkmission()
		
		drawmap()
		updateplanes()
		dologpoints()
		drawfixies()
		drawinfobox()
		drawconsole()
		drawintro()
		pg.display.update()
		clock.tick(int(tact))
		scrollconsole()
		doscore()
	
def resize():
	#scale points to resolution
	global pointsx
	global pointsy
	global warndis
	
	xfaktor = float(sw) / 1000.0
	yfaktor = float(sh) / 780.0
	#print xfaktor
	#print yfaktor
	if (len(pointsx) > 0):
		for i in range(len(pointsx)):
			pointsx[i] = float(pointsx[i]) * float(xfaktor)
			pointsy[i] = float(pointsy[i]) * float(yfaktor)
	if (len(fxs) > 0):
		for j in range(len(fxs)):
			fxs[j] = float(fxs[j]) * float(xfaktor)
			fys[j] = float(fys[j]) * float(yfaktor)
			
	#resize warning distance
	warndis = int(float(warndis) * float(yfaktor))
		
	
def checkalarm():
	global alarm
	num = 0
	for i in range(nplanes):
		if (fstates[i] == "danger"):
			num = num + 1
	#print num, " - ", alarm
	if (num == 0 and alarm == 1):
		pg.mixer.music.stop()
		alarm = 0
		log("Alarm OFF")
	elif (num >= 1 and alarm == 0):
		pg.mixer.music.play(100)
		alarm = 1
		log("Alarm ON")
		
	#while pg.mixer.music.get_busy():
	#	clock.tick(30)
	
	
def drawfixies():
	if (int(l_intro_wait) < 0): #if intro is over
		#passed / failes screen
		if (mission == "passed"):
			lab = pg.image.load(os.path.join("images/passed.png"))
			labscaled = pg.transform.scale(lab, (sw, sh))
			screen.blit(labscaled, (0,0))
		if (mission == "failed"):
			lab = pg.image.load(os.path.join("images/failed.png"))
			labscaled = pg.transform.scale(lab, (sw, sh))
			screen.blit(labscaled, (0,0))
			#scale map to resolution
		
		
		
		#lbottom bar
		screen.blit(bottomimg, (0, (resy - 20)))
		screen.blit(topimg, (0, 0))
		#things that are not displayed at the end
		if (mission == ""):		
		#version label
			sfont = pg.font.SysFont("Arial Black", 13)
			
			if (int(speed) == int(nspeed)): versionlabel = sfont.render(version, 1, (180, 180, 180))
			#if (int(speed) > int(nspeed)): speedlabel = sfont.render("Speed increased (+" + str(speed - nspeed) + ")", 1, (255, 20, 20))
			#if (int(speed) < int(nspeed)): speedlabel = sfont.render("SPEED DECREASED (" + str(speed - nspeed) + ")", 1, (255, 50, 20))
			
			screen.blit(versionlabel, (sw - 40, sh - 21))
			
			
		#elapsed time
		#sfont = pg.font.SysFont("Arial", 14)
		#elt = int((time.time() - starttime))
		#timelabel = sfont.render("Elapsed time: " + str(elt) + "s", 1, (255, 255, 255))
		#screen.blit(timelabel, (10, sh - 17))
		
		#sound label
		sfont = pg.font.SysFont("Arial", 14)
		if (psound == True): timelabel = sfont.render("Sound: on", 1, (255, 255, 255))
		if (psound == False): timelabel = sfont.render("Sound: off", 1, (255, 255, 255))
		screen.blit(timelabel, (10, sh - 17))
		
		#score label
		sfont = pg.font.SysFont("Arial", 14)
		scorelabel = sfont.render("Score: " + str(int(score)), 1, (255, 255, 255))
		screen.blit(scorelabel, ((sw / 2) - 20, sh - 17))
		
		myfont1 = pg.font.SysFont("Arial", 20) 
		myfont2 = pg.font.SysFont("Arial", 16) 
		
		infolabel = myfont1.render(textl1, 1, (255, 255, 255))
		screen.blit(infolabel, (10, 5))
		
		#line 2
		textl2 = "lost: " + str(planes_lost) + " // failed: " + str(planes_dead) + " // completed: " +  str(planes_landed) + " // Ground at " + cfg.get("map", "ground") + "ft"
		infolabel2 = myfont2.render(textl2, 1, (255, 255, 255))
		screen.blit(infolabel2, (10, 25))

		

	
def createplanes(n):
	for i in range(n):
		rn = rname()   # create a  random flight number
		tmpfnumber = rn.create()
		fhead = tmpfnumber + "\n/" 
		fnumbers.append(tmpfnumber)
		
		tmpheadingn = random.randint(1,8) #create a random heading
		fheadings.append(tmpheadingn)
		
		tmpx = random.randint(50, resx - 50) #create random coordinates
		tmpy = random.randint(50, resy - 30)
		fxs.append(tmpx)
		fys.append(tmpy)
		
		fstates.append("nop")
		ftags.append("none")
		
		fnearest.append("---")
		sp = float()
		sp = random.randint(8,17)
		sp2 = float()
		sp2 = float(sp) / float(10)
		#print sp2
		fspeed.append(sp2)
		fspeedf.append(sp2)
		fan.append("-")
		talt = random.randint((int(int(cfg.get("map", "ground")) / 100) + 3), (int(int(cfg.get("map", "ground")) / 100) + 3) + 15) * 100
		falt.append(talt)
		faltf.append(talt)
		fselected.append("f")
		
	if (cfg.get("splanes", "planex") != ""):
		xs = cfg.get("splanes", "planex").split(",")
		ys = cfg.get("splanes", "planey").split(",")
		dirs = cfg.get("splanes", "planedir").split(",")
		nums = cfg.get("splanes", "planenum").split(",")
		tag = cfg.get("splanes", "planetag").split(",")
		spee = cfg.get("splanes", "planespeed").split(",")
		alt = cfg.get("splanes", "planealt").split(",")
		for i2 in range(len((cfg.get("splanes", "planex").split(",")))):
			fnumbers[i2] = nums[i2]
			fxs[i2] = int(xs[i2])
			fys[i2] = int(ys[i2])
			fheadings[i2] = int(dirs[i2])
			ftags[i2] = tag[i2]
			fspeed[i2] = spee[i2]
			fspeedf[i2] = spee[i2]
			falt[i2] = alt[i2]
			faltf[i2] = alt[i2]
	
			
		
		
		
			
def updateplanes():
	#os.system("clear")
	global linterval
	global rcircler
	global rcircler2
	global rcup
	global rcup2
	
	#circle "glowing"
	if (rcup == True):
		rcircler = rcircler + 12
		if (rcircler > 225):
			rcup = False
	else:
		rcircler = rcircler - 12
		if (rcircler < 125):
			rcup = True

	if (rcup2 == True):
		rcircler2 = rcircler2 + 30
		if (rcircler2 > 240):
			rcup2 = False
	else:
		rcircler2 = rcircler2 - 30
		if (rcircler2 < 125):
			rcup2 = True	
		

	if (gecalced == calcinterval and spause == False):linterval = linterval - 1
	#print linterval
	
	for i in range(nplanes):
		
		#altitude
		#print fspeed[i]
		newx = fxs[i] #create new coordinates depending on heading
		newy = fys[i]
		xfaktor = float(sw) / 1000.0
		yfaktor = float(sh) / 780.0
		#if (spause == False):
		if (spause == False):
			 #for logpoints interval
			#if (gecalced == calcinterval and fstates[i] != "dead"):
			if (fstates[i] != "dead"):
				
				if (fheadings[i] == 1): #north
					newy = newy - speed * float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)
				elif (fheadings[i] == 2): #east
					newx = newx + speed * float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)
				elif (fheadings[i] == 3): #south
					newy = newy + speed * float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)	
				elif (fheadings[i] == 4): #west
					newx = newx - speed * float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)
				elif (fheadings[i] == 5): #north-east
					newy = newy - speed * float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)
					newx = newx + speed * float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)
				elif (fheadings[i] == 6): #south-east
					newx = newx + speed * float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)
					newy = newy + speed * float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)
				elif (fheadings[i] == 7): #south-west
					newy = newy + speed * float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)
					newx = newx - speed	* float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)
				elif (fheadings[i] == 8): #north-west
					newx = newx - speed * float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)
					newy = newy - speed * float(fspeed[i]) * ((xfaktor * yfaktor) / 2.0) * (calcinterval // 2)
			
		myfont = pg.font.SysFont("Courier New", 16) # draw aircrafts
		
		ilabel = myfont.render(fnumbers[i], 1, (0, 255, 0))  # flagged aircrafts
		dislabel = myfont.render(fnumbers[i], 1, (0, 255, 0))  # flagged aircrafts
		
		#front line that shows heading
		flx = 0
		fly = 0
		leng = warndis + int(0.5 * float(warndis))
		if (fheadings[i] == 1):
			flx = int(fxs[i])
			fly = int(fys[i]) - leng
		elif (fheadings[i] == 2):
			flx = int(fxs[i]) + leng
			fly = int(fys[i])
		elif (fheadings[i] == 3):
			flx = int(fxs[i])
			fly = int(fys[i]) + leng
		elif (fheadings[i] == 4):
			flx = int(fxs[i]) - leng
			fly = int(fys[i])
		elif (fheadings[i] == 5):
			flx = int(fxs[i]) + leng
			fly = int(fys[i]) - leng
		elif (fheadings[i] == 6):
			flx = int(fxs[i]) + leng
			fly = int(fys[i]) + leng
		elif (fheadings[i] == 7):
			flx = int(fxs[i]) - leng
			fly = int(fys[i]) + leng
		elif (fheadings[i] == 8):
			flx = int(fxs[i]) - leng
			fly = int(fys[i]) - leng
		
		sffx = ""
		
		if (int(falt[i]) != int(faltf[i])): sffx = str("->" + str(faltf[i]))
		
		if (fstates[i] == "danger"): 
			ilabel = myfont.render(fnumbers[i], 1, (255, 50, 50))
			# draw marker
			screen.blit(posred, (fxs[i] - 7, fys[i] - 3))
			#draw distance to next aircraft
			dislabel = myfont.render("DIS " + str(int(fnearest[i])), 1, (255, 50, 50))
			
			#draw connecting line
			pg.draw.line(screen, (150, 150, 150), (fxs[i], fys[i]), (fxs[fan[i]], fys[fan[i]])) #connect line
			pg.draw.line(screen, (220,0,0), (fxs[i],fys[i]), (flx,fly)) # front line
			
			pg.draw.circle(screen, (rcircler2,0,0), (int(fxs[i]),int(fys[i])), int(warndis), 1) #warning circle
			if (sel == i): #if this plane is selected 
				pg.draw.circle(screen, (rcircler2,0,0), (int(fxs[i]),int(fys[i])), int(warndis), 2) #ibigger warning crcle
				dislabel = myfont.render("DIS " + str(int(fnearest[i])), 1, (255, rcircler, rcircler))
				ilabel = myfont.render(fnumbers[i], 1, (255, rcircler, rcircler))
		if (fstates[i] == "nop"): 
			ilabel = myfont.render(fnumbers[i], 1, (0, 255, 0))
			
			# draw marker
			
			screen.blit(posgreen, (fxs[i] - 7, fys[i] - 3))
			
			#draw distance to next aircraft
			dislabel = myfont.render("ALT " + str(falt[i]) + sffx, 1, (0, 255, 0))
			
			if (sel == i): #if this plane is selected 
				pg.draw.circle(screen, (0,rcircler,0), (int(fxs[i]),int(fys[i])), warndis, 2) #info crcle
				dislabel = myfont.render("ALT " + str(falt[i]) + sffx, 1, (rcircler, 255, rcircler))
				ilabel = myfont.render(fnumbers[i], 1, (rcircler, 255, rcircler))
			elif (altcheck(falt[i],falt[sel]) == True): #or has a similar altitude
				pg.draw.circle(screen, (0,200,0), (int(fxs[i]),int(fys[i])), int(warndis), 1) #info crcle
				

		if (fstates[i] == "dead"): 
			ilabel = myfont.render(fnumbers[i], 1, (125, 125, 125))
			dislabel = myfont.render("", 1, (0, 0, 0))
			screen.blit(deadimg, (fxs[i] - 7, fys[i] - 3))
			
		if (fstates[i] != "dead"):
			#screen.blit(ilabel, (newx, newy))
			
			fxs[i] = newx # save new coordinates
			fys[i] = newy
			
		#if (fselected[i] == "t"):
		#	ilabel = myfont.render(fnumbers[i], 1, (rcircler / 2, 255, rcircler / 2))
		#	if (sel == 1): ilabel = myfont.render(fnumbers[i], 1, (255, rcircler / 2, rcircler / 2))

			
		screen.blit(ilabel, (newx, newy))
		screen.blit(dislabel, (newx, newy + 15))
		#print fnumbers[i], ": ", fxs[i], " / ", fys[i], " - ", pointsx[0], " / ", pointsy[0] 


def checkcollision():
	global planes_dead
	
	#print "Planes (flying) ========================" #for screen
	#pcount = 0
	for i in range(nplanes):
		nearest = int()
		if (fstates[i] != "dead"): #wenn nicht tot	
			cd = CollDetec()
			x = fxs[i]
			y = fys[i]
			i2 = 0
			tmpn = 10000 
			pcount = 0
			for i2 in range(nplanes): #naehestes flugzeug suchen
				if (fstates[i2] != "dead"):
					pcount = pcount + 1
					if (i2 != i): 
						dist = cd.getdistance(x,y,fxs[i2],fys[i2])
						if (dist < tmpn):
							tmpn = dist
							nearest = i2
							fan[i] = i2
		
				
			#log(str(pcount))
		# auf naehe checken
		#print fnumbers[i], ": ", fnumbers[nearest], " Status: ", fstates[nearest] ," Distance: ", tmpn, " coordinates: ", fxs[i], " / ", fys[i] #for screen
			if (nearest != ""):
				fnearest[i] = tmpn
		
				cd.dis = warndis #wann warnung?
				if (cd.iscollision(x,y,fxs[nearest],fys[nearest]) == True and altcheck(falt[i], falt[nearest])): #wenn zu nahe
					if (int(pcount) != 1): # NECESSARY? DOES EVERYTHING WORK CORRECTLY?
					#if (fstates[nearest] != "dead"):
						fstates[i] = "danger"
				elif (cd.iscollision(x,y,fxs[nearest],fys[nearest]) == False or altcheck(falt[i], falt[nearest]) == False): #wenn nicht
					fstates[i] = "nop"
			
		#auf kollision checken	
				cd.dis = 8 #wann tot?
				
				if (cd.iscollision(x,y,fxs[nearest],fys[nearest]) == True and altcheck(falt[i], falt[nearest])): #wenn kollidiert
					if (pcount != 1):
						fstates[i] = "dead" #auf tot stellen
						fstates[nearest] = "dead" #auf tot stellen
						deaths = planes_dead
						planes_dead = deaths + 2
						explosion.play()
						log(fnumbers[i] + " collided with " + fnumbers[nearest])
				if(float(falt[i]) <= ground): #ground collision
					if (fstates[i] != "dead"): #wenn nicht tot	
						fstates[i] = "dead" #auf tot stellen
						deaths = planes_dead
						planes_dead = deaths + 1
						explosion.play()
						log(fnumbers[i] + " crashed into ground")
				
				
def drawmap():
	global lastmap
	global maps
	global passedimgy
	global spause
	#print lastmap, " von ", len(maps), ": ", maps[lastmap]
	
	if (len(maps) > lastmap):
		lastmap = lastmap + 1
	if (len(maps) == lastmap):
		lastmap = 0
	
	
	#scale map to resolution
	#mapscaled = pg.transform.scale(mapstoload[lastmap], (sw, sh)) #maps are scaled in game load now
	screen.blit(mapstoload[lastmap], (0,0))
	lab = 0

	
	
	
def checkmission():
	global mission
	global msoundp
	global fxs
	global fys
	global fstates
	global falt
	global fnumbers
	global ftags
	global fspeed
	global ftags
	global fheadings
	global planes_dead
	global planes_lost
	global planes_landed
	global stime
	global fan
	global fselected
	global fnearest
	
	#FIXME: import command does not run in windows
	lev = __import__(os.path.join("levels", cfg.get("mission","script")))
	miss = lev.mission()
	
	#update variables
	fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime = miss.doupdate(fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime)
	
	
	
	if (miss.ispassed(fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime) == "yes"):
		mission = "passed"
		if (msoundp == 0):
			explosion.stop()
			lost.stop()
			land.stop()
			msoundp = 1
			log("Level passed")
			passed.play()
	if (miss.ispassed(fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime) == "no"):
		mission = "failed"
		if (msoundp == 0):
			msoundp = 1
			log("Level failed")
			failed.play()
	
	

def checkpoints():
	#print "Planes (flying) ========================" #for screen
	global planes_landed
	global planes_dead
	global planes_lost
	for i in range(nplanes): #jedes flugzeug ueberpruefen, ob es einen sonderpunkt erwischt hat
		if (fstates[i] != "dead"):
			#print len(pointsx)	
			for i2 in range(len(pointsx)): #fuer jeden punkt
				cd = CollDetec()
				#print fnumbers[i], ": ", fxs[i], " / " , fys[i], " ---- " , pointsx[i2], " / " , pointsy[i2], " // ",pointsdis[i2], " // ",pointsdir[i2], " / ",fheadings[i]
				#print cd.getdistance(int(fxs[i]), int(fys[i]), int(pointsx[i2]), int(pointsy[i2]))
				if (float(cd.getdistance(int(fxs[i]), int(fys[i]), int(pointsx[i2]), int(pointsy[i2]))) <= float(pointsdis[i2])):
					if (pointstag[i2] == "l" and altcheck(int(falt[i]),int(pointsalt[i2])) and (int(fheadings[i]) == int(pointsdir[i2]))):#wenn landepunkt
						fstates[i] = "dead"
						planes_landed = planes_landed + 1
						land.play()
						log(fnumbers[i] + " reached its destination")
					elif (pointstag[i2] == "d" and int(falt[i]) <= int(pointsalt[i2])): #wenn totpunkt
						print(falt[i], " - ", pointsalt[i2])
						fstates[i] = "dead"
						planes_dead = planes_dead + 1
						explosion.play()
						log(fnumbers[i] + " crashed into something")
						

def checklost():
	for i in range(nplanes):
		if (fstates[i] != "dead"):
			global planes_lost
			if ((fxs[i] < -60) or (fxs[i] > sw + 50) or (fys[i] < -20) or (fys[i] > sh + 20)):
				fstates[i] = "dead"
				planes_lost = planes_lost + 1	
				lost.play()
				log(fnumbers[i] + " got lost")
			
def killallplanes():
	global spause
	global alarm
	#alarm = 0
	spause = True
	pg.mixer.music.stop()
	#for i in range(nplanes):
	#	fstates[i] = "dead"
	#	falt[i] = 1000000

	
def restart_program():
	print("[End]")
	if (mission == "passed"):
		python = sys.executable
		os.execl(python, python, "main.py", cfg.get("level","unlocks"))		
	else:
		python = sys.executable
		os.execl(python, python, * sys.argv)		
		
def __import__(name, globals=None, locals=None, fromlist=None):
	try:
		return sys.modules[name]
	except KeyError:
		pass

	spec = importlib.util.spec_from_file_location(name, name + ".py")
	module = importlib.util.module_from_spec(spec)
	sys.modules[name] = module
	spec.loader.exec_module(module)
	return module
			
def altcheck(a1,a2):
	diff = int(a1) - int(a2)
	if ((diff < 200) and (diff > -200)):
		return True
	elif ((diff > 200) or (diff < -200)):
		return False
		
def drawinfobox():
	global textl3
	global textl4
	global textl5
	global textl6
	global textl7
	if (spause == True):#
		tit = "Game Paused"
		if (int(l_intro_wait) > 0): tit = "Press B to start!"#if intro is NOT over
		titc = (200, 200, 255)
		if (mission == "passed"):
			tit = "Level Passed"
			titc = (50, 255, 50)
			textl3 = "Press R to continue."
			textl4 = ""
			textl5 = ""
			textl6 = ""
			textl7 = ""
		if (mission == "failed"):
			tit = "Level Failed"
			titc = (255, 0, 0)
			textl3 = "Press R to try again."
			textl4 = ""
			textl5 = ""
			textl6 = ""
			textl7 = ""
	
		font1 = pg.font.SysFont("Arial", 20) # draw aircrafts
		font2 = pg.font.SysFont("Arial", 16) # draw aircrafts
		font3 = pg.font.SysFont("Arial", 18) # draw aircrafts
		
		pauset = font1.render(tit, 1, titc)
		screen.blit(pauset, (10, 50))
		
		desc = font2.render(textl3, 1, (220, 220, 255))
		screen.blit(desc, (10, 70))

		info = font2.render(textl4, 1, (255, 255, 255))
		screen.blit(info, (10, 85))
		
		info = font2.render(textl5, 1, (255, 255, 255))
		screen.blit(info, (10, 100))
		
		info = font2.render(textl6, 1, (255, 255, 255))
		screen.blit(info, (10, 115))
		
		info = font2.render(textl7, 1, (255, 255, 255))
		screen.blit(info, (10, 130))
		
def dologpoints():
	global logsx1
	global logsx2
	global logsx3
	global logsy1
	global logsy2
	global logsy3
	global linterval
	#print "E: ", linterval
	if (linterval == 0 and spause == False): #logpoints in zeitabstand zeichnen)
		#print "done"
		logsx3 = list(logsx2)
		logsy3 = list(logsy2)
		logsx2 = list(logsx1)
		logsy2 = list(logsy1)
		logsx1 = list(fxs)
		logsy1 = list(fys)
		linterval = int(tact / 2) # /2 for not printing them to often
	for i1 in range(len(logsx1)):
		if (fstates[i1] != "dead"):
			drawer = pointimg
			screen.blit(drawer, (int(logsx1[i1]), int(logsy1[i1])))
	for i2 in range(len(logsx2)):
		if (fstates[i2] != "dead"):
			drawer = pointimg
			screen.blit(drawer, (int(logsx2[i2]), int(logsy2[i2])))
	for i3 in range(len(logsx3)):
		if (fstates[i3] != "dead"):
			drawer = pointimg
			screen.blit(drawer, (int(logsx3[i3]), int(logsy3[i3])))

def drawconsole():
	if (int(l_intro_wait) < 0):
		con = pg.font.SysFont("Courier New", 14) 
		cl1 = con.render(cline1, 1, (255, 255, 255))
		screen.blit(cl1, (10, sh - 50 + cscroll))		
			
		cl2 = con.render(cline2, 1, (220, 220, 220))
		screen.blit(cl2, (10, sh - 65 + cscroll))		
		
		cl3 = con.render(cline3, 1, (190, 190, 190))
		screen.blit(cl3, (10, sh - 80 + cscroll))		
			
		cl4 = con.render(cline4, 1, (160, 160, 160))
		screen.blit(cl4, (10, sh - 95 + cscroll))		
		
		cl5 = con.render(cline5, 1, (130, 130, 130))
		screen.blit(cl5, (10, sh - 110 + cscroll))		
		
		cl6 = con.render(cline6, 1, (100, 100, 100))
		screen.blit(cl6, (10, sh - 125 + cscroll))
		
		cl7 = con.render(cline7, 1, (70, 70, 70))
		screen.blit(cl7, (10, sh - 140 + cscroll))
		
def log(ltext):
	global cline1
	global cline2
	global cline3
	global cline4
	global cline5
	global cline6
	global cline7
	global cscroll
	cline7 = cline6
	cline6 = cline5
	cline5 = cline4
	cline4 = cline3
	cline3 = cline2
	cline2 = cline1
	elt = int(time.time() - starttime)
	elt2 = float(time.time() - starttime)
	#cline1 = str("[" + str(elt) + "] " + ltext)
	cline1 = str(ltext)
	print(str(str(elt2) + ": " + ltext))
	cscroll = 15
		
def adjust():
	if (len(falt) != len(faltf)):#wenn flugezeug durch levelscript hinzugefuegt, ergaenze werte um fehler zu verhindern
		log("Plane started.")
		faltf.append(int(ground) + 600)
	if (len(fspeed) != len(fspeedf)):
		fspeedf.append(1.2)
	for i in range(len(falt)):
		#altitude
		if (int(falt[i]) < int(faltf[i])): falt[i] = int(falt[i]) + 5
		if (int(falt[i]) > int(faltf[i])): falt[i] = int(falt[i]) - 5
		#speed
		if (float(fspeed[i]) < float(fspeedf[i])): fspeed[i] = float(fspeed[i]) + 0.015
		if (float(fspeed[i]) > float(fspeedf[i])): fspeed[i] = float(fspeed[i]) - 0.015
		
def scrollconsole():
	global cscroll
	if (cscroll > 0): cscroll = cscroll - 4
	

	
def drawintro():
	global l_intro_color
	global l_intro_wait
	global spause
	
	if (spause == False): 
		l_intro_wait = l_intro_wait - 2
		l_intro_color = l_intro_color -10
	if (int(l_intro_wait) > 0):
		#draw intro text
		bigfont = pg.font.SysFont("Arial Black", 60) 
		bigtext = bigfont.render(textl1, 1, (l_intro_color, l_intro_color, l_intro_color))
		screen.blit(bigtext, (20, (sh - 100)))
	#if (int(l_intro_wait) == 0):
	#	spause = False
	
		
def soundoff():
	global explosion
	global lost
	global failed
	global passed
	global land
	global start
	global start2
	
	#load silence in all sound variables
	#FIXME this code is a mess
	explosion = pg.mixer.Sound(os.path.join("sound/silence.wav"))
	lost = pg.mixer.Sound(os.path.join("sound/silence.wav"))
	failed = pg.mixer.Sound(os.path.join("sound/silence.wav"))
	passed = pg.mixer.Sound(os.path.join("sound/silence.wav"))
	land = pg.mixer.Sound(os.path.join("sound/silence.wav"))
	start = pg.mixer.Sound(os.path.join("sound/silence.wav"))
	start2 = pg.mixer.Sound(os.path.join("sound/silence.wav"))
	pg.mixer.music.load(os.path.join("sound/silence.wav"))
	
	time.sleep(0.1)

def soundon():
	global explosion
	global lost
	global failed
	global passed
	global land
	global start
	global start2
	
	#reload all sound
	#FIXME this code is a mess
	explosion = pg.mixer.Sound(os.path.join("sound/explosion.wav"))
	lost = pg.mixer.Sound(os.path.join("sound/lost.wav"))
	failed = pg.mixer.Sound(os.path.join("sound/failed.wav"))
	passed = pg.mixer.Sound(os.path.join("sound/passed.wav"))
	land = pg.mixer.Sound(os.path.join("sound/land.wav"))
	start2 = pg.mixer.Sound(os.path.join("sound/start2.wav"))
	pg.mixer.music.load(os.path.join("sound/alert.wav"))
	
	time.sleep(0.1)
	
def doscore():
	global score
	calcer = scoremod()
	calcer.done = planes_landed
	calcer.failed = planes_dead + planes_lost
	calcer.ptime = stime
	calced_score = calcer.calc()
	score = calced_score
	

	
	
	
if __name__ == '__main__': main()
