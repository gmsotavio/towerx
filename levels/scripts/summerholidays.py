#summerholidays Mission Script
#Author: Julian Wienand <julianibus Software>
#Licence: GPL

class mission:
	
	def __init__(self):
		self.dis = 1

	
	def ispassed(self, fxs, fys, fstates, planes_dead, planes_lost, planes_landed):
		toreturn = "n"
		if (planes_landed >= 14):
			toreturn = "yes"
		elif ((planes_lost + planes_dead) >= 2):
			toreturn = "no"
			
		return toreturn
		
		
		

			

		
	
