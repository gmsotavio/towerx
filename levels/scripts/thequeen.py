#The Queen Mission Script
#Author: Julian Wienand
#Licence: GPL

#from graphics import *
import pygame as pg
import os
from PIL import Image

class mission:
	
	def __init__(self):
		self.dis = 1

	
	def ispassed(self, fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime):
		toreturn = "n"
		if ((int(planes_landed) > 0) and (fstates[1] == "dead")):
			toreturn = "yes"
		#if ((int(planes_landed) == 1) and (fstates[2] != "dead")):
		#	toreturn = "no"
		elif (int(planes_lost + planes_dead) > 0):
			toreturn = "no"
			
		return toreturn
	def doupdate(self, fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime):
		im = pg.image.load(os.path.join("levels/scripts/data/heathrow.gif"))
		pixel = pg.transform.scale(im,(1000,780))
		
		for i in range(len(fxs)):
			if (fstates[i] != "dead"):
				falt[i] = 800
			
				r, g, b, t = pixel.get_at([fxs[i],fys[i]] )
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
		
		

			

		
	
