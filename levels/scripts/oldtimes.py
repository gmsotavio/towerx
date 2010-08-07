#Old times Mission Script
#Author: Julian Wienand <julianibus Software>
#Licence: GPL

import random
from collisiondetection import CollDetec
import math

class mission:
	
	def __init__(self):
		self.dis = 1

	
	def ispassed(self, fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime):
		toreturn = "n"
		
		
		if (planes_landed >= 2):
			toreturn = "yes"
		elif ((planes_lost + planes_dead) > 0):
			toreturn = "no"
			
		return toreturn
			
	def doupdate(self, fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime):
		cd = CollDetec()
			
		if (cd.getdistance(fxs[0], fys[0], fxs[1], fys[1]) < 80):
			if (int(falt[1]) > int(falt[0])): falt[0] = int(falt[0]) + 5
			if (int(falt[1]) < int(falt[0])): falt[0] = int(falt[0]) - 5
			
		
		if (cd.getdistance(fxs[0], fys[0], fxs[1], fys[1]) < 70):
			fheadings[0] = int(fheadings[1])

			
							
		return fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime
		#return fxs
		
		

			

		
	
