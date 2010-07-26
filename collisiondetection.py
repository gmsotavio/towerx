#Collision Detection Module for Tower
#Author: Julian Wienand <julianibus Software>
#Licence: GPL

import math

class CollDetec:
	
	def __init__(self):
		self.dis = 1

	
	def iscollision(self, x1, y1, x2, y2):
		
		realdis = math.sqrt(((x1 - x2) * (x1 - x2)) + ((y1 - y2) * (y1 - y2)))

		return realdis < self.dis
		
	def getdistance(self, x1, y1, x2, y2):
		
		realdis = math.sqrt(((x1 - x2) * (x1 - x2)) + ((y1 - y2) * (y1 - y2)))

		return realdis
			

		
	
