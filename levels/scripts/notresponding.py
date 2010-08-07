#notresponding Mission Script
#Author: Julian Wienand <julianibus Software>
#Licence: GPL

class mission:
	
	def __init__(self):
		self.dis = 1

	
	def ispassed(self, fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime):
		toreturn = "n"
		if ((planes_dead) >= 2):
			if (fstates[0] == "dead"):
				toreturn = "yes"
		elif ((planes_lost + planes_dead + planes_landed) > 1):
			if (fstates[0] == "nop"):
				toreturn = "no"
			if (fstates[0] == "dead"):
				if (fstates[1] == "nop" and fstates[2] == "nop"):
					toreturn = "no"			
		elif ((planes_lost + planes_dead + planes_landed) == 1):
			toreturn = "no"
		return toreturn
		
	def doupdate(self, fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime):
		return fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime
		

			

		
	
