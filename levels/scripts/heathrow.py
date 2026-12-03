#Heathrow Mission Script
#Author: Julian Wienand <julianibus Software>
#Licence: GPL

#from graphics import *
import pygame as pg
import os
import configparser

class mission:
	
	def __init__(self):
		self.dis = 1

	
	def ispassed(self, fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime):
		toreturn = "n"
		if (planes_landed >= 4):
			toreturn = "yes"
		elif ((planes_lost + planes_dead) > 0):
			toreturn = "no"
			
		return toreturn
	def doupdate(self, fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime):
		cfgg = configparser.ConfigParser()
		cfgg.read(os.path.join("towerx.conf"))
		resx = int(cfgg.get("config", "resx"))
		resy = int(cfgg.get("config", "resy"))
		image = pg.image.load(os.path.join("levels/scripts/data/heathrow.gif"))
		im = pg.transform.scale(image, (resx, resy))
		
		pixel = pg.transform.scale(im,(resx,resy))
		
		for i in range(len(fxs)):
			falt[i] = 800
			
			r, g, b, t = pixel.get_at([int(fxs[i]),int(fys[i])] )
			if (r < 245 or g < 245 or b < 245):
				fstates[i] = "dead"
				planes_dead = planes_dead + 1
		
		sel = 0
		for i2 in range(len(fselected)):
			if (fselected[i2] == "t"): sel = i2
			
		keyinput = pg.key.get_pressed()
		if keyinput[pg.K_0]:
			fspeed[sel] = 0.0
		elif keyinput[pg.K_x]:
			fspeed[sel] = 3.0
				
		

		
		
		
		
		return fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime
		
		

			

		
	
