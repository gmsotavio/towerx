"""
Towerx level manager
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


import pygame as pg
import os 
import configparser
import time
import sys
screen = pg.display.set_mode((100, 100))
pg.display.set_caption('Towerx')

cfgg = configparser.ConfigParser()
cfgg.read(os.path.join("towerx.conf"))

version = cfgg.get("config", "version")

black = (0,0,0)
white = (255,255,255)
pg.init()	
sw = 430
sh = 430
screen = pg.display.set_mode((sw, sh))

sellevel = cfgg.get("config", "level")
levdis = "tutorial"
#lastlevel = "tutorial"
fcount = 1
levels = list()

l_level_move = 10
r_level_move = 10

for i in range(100):
	levels.append("tutorial")

icon = pg.image.load(os.path.join('images/icon.png'))
pg.display.set_icon(icon)

mode = "mission"

def main():
	global sellevel
	global levdis
	global fcount
	global l_level_move
	global r_level_move
	pg.init()
	ocoord = 10
	menuco = 430
	
	
	sw = 430
	sh = 430
	screen = pg.display.set_mode((sw, sh))
	clock = pg.time.Clock()
	pg.display.set_caption('Towerx')
	#pg.display.set_mode((600, 480), pg.FULLSCREEN)
	
	background = pg.image.load(os.path.join("images/menubg.jpg"))
	backgroundRect = background.get_rect()
	
	#playmusic("music/menumusic.mp3")


	pg.display.flip()
	
	running = True
	
	while running:
		event = pg.event.poll()
		keyinput = pg.key.get_pressed()
		if keyinput[pg.K_ESCAPE]:
			cfgg.set("config", "level", sellevel)
			wo = open("towerx.conf", 'w+')
			cfgg.write(wo)
			raise SystemExit
		elif event.type == pg.QUIT:
			cfgg.set("config", "level", sellevel)
			wo = open("towerx.conf", 'w+')
			cfgg.write(wo)
			running = False
		elif keyinput[pg.K_SPACE]:
			#pg.mixer.music.stop()
			#screen.fill(black)
			#pg.display.quit()
			screen.fill(white)
			myfont = pg.font.SysFont("Arial", 20)
			infol = myfont.render("You're playing: " + sellevel, 1, (50,50,50))
			screen.blit(infol, (10, 10))
			pg.display.update()
			
			os.system(str(sys.executable + " main.py " + sellevel))
			#raise SystemExit
			#pg.mixer.music.play()
		elif keyinput[pg.K_RIGHT]:
			time.sleep(0.2)
			#animation
			l_level_move = 9
		elif keyinput[pg.K_LEFT]:
			#levdis = "tutorial"
			#sellevel = "tutorial"
			time.sleep(0.2)
			r_level_move = 11

		
		screen.fill(white)
		screen.blit(background, backgroundRect)
		if (mode == "mission"): update(ocoord, menuco)
		#pg.display.flip()
		llevelmove()
		rlevelmove()
		pg.display.update()
		clock.tick(30)
		
def update(movetext, menuco):
	top = pg.image.load(os.path.join('images/top.png'))
	screen.blit(top, (-1,-1))
	
	cfg = configparser.ConfigParser()
	cfg.read(os.path.join("levels/" + sellevel + ".cfg"))
	
	#print "lol"
	createtitle("Towerx", movetext, 10, white)
	#menu
	myfont = pg.font.SysFont("Arial", 20)
	menu = myfont.render("Use arrow  keys to select level.", 1, (10,10,10))
	screen.blit(menu, (10, 100))
	
	myfont = pg.font.SysFont("Arial Black", 40)
	menu = myfont.render(cfg.get("level","name"), 1, (0,0,255))
	screen.blit(menu, (l_level_move + r_level_move - 10, 130))
	
	myfont = pg.font.SysFont("Arial", 12)
	il1 = myfont.render(cfg.get("level","description"), 1, (10,10,255))
	screen.blit(il1, (10, 185))
	
	myfont = pg.font.SysFont("Arial", 15)
	il1 = myfont.render("Ground at: " + cfg.get("map","ground") + "ft", 1, (10,10,255))
	screen.blit(il1, (10, 220))
	
	myfont = pg.font.SysFont("Arial", 15)
	il2 = myfont.render("Planes at beginning: " + cfg.get("game","nplanes"), 1, (10,10,255))
	screen.blit(il2, (10, 240))
	
	myfont = pg.font.SysFont("Arial", 15)
	il3 = myfont.render("Next level: " + cfg.get("level","unlocks"), 1, (10,10,255))
	screen.blit(il3, (10, 280))
	
	myfont = pg.font.SysFont("Arial", 15)
	il4 = myfont.render("Previous level: " + levels[fcount -1], 1, (10,10,255))
	screen.blit(il4, (10, 300))
	
	myfont = pg.font.SysFont("Arial", 18)
	menu = myfont.render("Then hit SPACE to start! (or ESC to quit)", 1, (30, 30, 30))
	screen.blit(menu, (10, 370))

	# infolabel
	myfont = pg.font.SysFont("Courier New", 12)
	ilabel = myfont.render("Towerx - Version " + version + " - developed by Julian Wienand", 1, (100, 100, 100))
	screen.blit(ilabel, (10, 415))
	
def updatecustom():
	print("not implementet yet")
	
		
def createtitle(stext, xpos, ypos, color):
	myfont = pg.font.SysFont("Arial", 70)
	label = myfont.render(stext, 1, color)
	screen.blit(label, (xpos, ypos))	
	
	
	
def playmusic(soundfile):

    clock = pg.time.Clock()
    pg.mixer.music.load(soundfile)
    pg.mixer.music.play()
    #while pg.mixer.music.get_busy():
    #    clock.tick(30)
    
def llevelmove():
	global sellevel
	global l_level_move
	global levels
	global fcount
	if (l_level_move < 10 and not l_level_move < -300): l_level_move = l_level_move - 30
	if (l_level_move < -300):
		l_level_move = 500	
		cfg = configparser.ConfigParser()
		cfg.read(os.path.join("levels/" + sellevel + ".cfg"))
		newlevel = str(cfg.get("level","unlocks"))
		levdis = cfg.get("level", "unlocks")
		sellevel = newlevel
		fcount = fcount + 1
		levels[fcount] = sellevel
		#l_level_move = 10
	if (l_level_move > 40): l_level_move = l_level_move - 30
	#if (l_level_move > 20 and l_level_move > 10): l_level_move = 10
	
def rlevelmove():
	global sellevel
	global r_level_move
	global levdis
	global fcount
	if (r_level_move > 10 and not r_level_move > 500): r_level_move = r_level_move + 30
	if (r_level_move > 500):
		r_level_move = -300	
		fcount = fcount - 1
		levdis = levels[fcount]
		sellevel = levels[fcount]
		#r_level_move = 10
	if (r_level_move < -20): r_level_move = r_level_move + 30
	#if (r_level_move < -20 and r_level_move < 9): r_level_move = 10

if __name__ == '__main__': main()
