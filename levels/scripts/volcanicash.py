#deadengine Mission Script
#Author: Julian Wienand <julianibus Software>
#Licence: GPL

class mission:
	
	def __init__(self):
		self.dis = 1

	
	def ispassed(self, fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime):
		toreturn = "n"
		if ((planes_landed) >= 4):
			if (fstates[0] == "dead"):
				toreturn = "yes"	
		elif ((planes_lost + planes_dead) > 0):
			toreturn = "no"
		return toreturn
		
	def doupdate(self, fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime):
		for i in range(len(fxs)):
			falt[i] = int(falt[i]) - 7
		
		return fnumbers, fxs, fys, fstates, falt, ftags, fheadings, fspeed, fan, fselected, fnearest, planes_dead, planes_lost, planes_landed, stime
		

			

		
	
