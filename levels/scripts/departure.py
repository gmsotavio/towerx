#departure Mission Script
#Author: Julian Wienand <julianibus Software>
#Licence: GPL

import random
import ConfigParser
import os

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
		cfgg = ConfigParser.ConfigParser()
		cfgg.read(os.path.join("towerx.conf"))
		resx = int(cfgg.get("config", "resx"))
		resy = int(cfgg.get("config", "resy"))
		xfaktor = float(resx) / 1000.0
		yfaktor = float(resy) / 780.0
		
		if (stime == 50):
			fnumbers.append("E-7638")
			fheadings.append(3)
			fxs.append(int(138 * xfaktor))
			fys.append(int(444 * yfaktor))
			fstates.append("nop")
			ftags.append("none")
			fnearest.append("---")
			fspeed.append(1.3)
			fan.append("-")
			falt.append(1300)
			fselected.append("f")	
		elif (stime == 125):
			fnumbers.append("N-6363")
			fheadings.append(3)
			fxs.append(int(138 * xfaktor))
			fys.append(int(444 * yfaktor))
			fstates.append("nop")
			ftags.append("none")
			fnearest.append("---")
			fspeed.append(1.3)
			fan.append("-")
			falt.append(1300)
			fselected.append("f")
		elif (stime == 200):
			fnumbers.append("S-2233")
			fheadings.append(3)
			fxs.append(int(138 * xfaktor))
			fys.append(int(444 * yfaktor))
			fstates.append("nop")
			ftags.append("none")
			fnearest.append("---")
			fspeed.append(1.3)
			fan.append("-")
			falt.append(1300)
			fselected.append("f")
			
		try:
			if (fstates[0] != "dead"):
				if (fys[0] < 10): fstates[0] = "dead"
				if (fys[0] < 10): planes_landed = planes_landed + 1
			if (fstates[1] != "dead"):			
				if (fxs[1] > (resx - 10)): fstates[1] = "dead"
				if (fxs[1] > (resx - 10)): planes_landed = planes_landed + 1
			if (fstates[2] != "dead"):			
				if (fys[2] < 10): fstates[2] = "dead"
				if (fys[2] < 10): planes_landed = planes_landed + 1
			if (fstates[3] != "dead"):			
				if (fys[3] > (resy - 20)): fstates[3] = "dead"
				if (fys[3] > (resy - 20)): planes_landed = planes_landed + 1

		except IndexError:
			print "Departure"
		
			
							
		return fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime
		#return fxs
		
		

			

		
	
