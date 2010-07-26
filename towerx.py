#!/usr/bin/python

# Tower Menu
# Author: <julianibus Software> Julian Wienand
# Licence: GPL


import pygame as pg
import os 
import message

black = (0,0,0)
white = (255,255,255)
pg.init()	
sw = 640
sh = 480
screen = pg.display.set_mode((sw, sh))

def main():
	pg.init()
	ocoord = 10
	menuco = 490
	
	
	sw = 600
	sh = 480
	screen = pg.display.set_mode((sw, sh))
	clock = pg.time.Clock()
	pg.display.set_caption('Tower') 
	#pg.display.set_mode((600, 480), pg.FULLSCREEN)

	background = pg.image.load("images/menubg.jpg")
	backgroundRect = background.get_rect()
	
	#playmusic("music/menumusic.mp3")


	pg.display.flip()
	
	running = True
	
	while running:
		event = pg.event.poll()
		keyinput = pg.key.get_pressed()
		if keyinput[pg.K_ESCAPE]:
			raise SystemExit
		elif event.type == pg.QUIT:
			running = False
		if keyinput[pg.K_SPACE]:
			#pg.mixer.music.stop()
			#screen.fill(black)
			#pg.display.quit()
			os.system("python main.py tutorial")
			#raise SystemExit
			#pg.mixer.music.play()
			
		# title label movement
		if (ocoord <= 200): ocoord = ocoord + 10
		#menu movement
		if (menuco >= 400): menuco = menuco - 8
		
		

		
		screen.fill(black)
		screen.blit(background, backgroundRect)
		update(ocoord, menuco)
		#pg.display.flip()
		pg.display.update()
		clock.tick(30)
		
def update(movetext, menuco):
	#print "lol"
	createtitle("Tower", movetext, 10, white)
	createmenu(150, menuco)

	# infolabel
	myfont = pg.font.SysFont("Courier New", 12)
	ilabel = myfont.render("Tower - Version 0.0.1 Alpha - developed by julianibus Software - Licence: GPL", 1, (255, 255, 255))
	screen.blit(ilabel, (10, 460))
	
		
def createtitle(stext, xpos, ypos, color):
	myfont = pg.font.SysFont("Arial", 70)
	label = myfont.render(stext, 1, color)
	screen.blit(label, (xpos, ypos))	
	

def createmenu(xpos, ypos):
	myfont = pg.font.SysFont("Courier New", 30)
	menu = myfont.render("Hit SPACE to play!", 1, (0, 255, 0))
	screen.blit(menu, (xpos, ypos))
	
	
def playmusic(soundfile):

    clock = pg.time.Clock()
    pg.mixer.music.load(soundfile)
    pg.mixer.music.play()
    #while pg.mixer.music.get_busy():
    #    clock.tick(30)

		


if __name__ == '__main__': main()
