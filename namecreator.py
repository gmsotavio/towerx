#Random flight name Creator for Tower
#Author: Julian Wienand <julianibus Software>
#Licence: GPL

import math
import random

class rname:
	
	def __init__(self):
		self.doit = True

	
 
	def create(self):
		if (self.doit == True):	
			flightletters = "AA", "LH", "AC", "AI", "BA", "BL", "AB", "CZ", "EK", "EN", "FA", "GW", "AF", "IR", "JA", "KA", "KQ", "LD", "MY", "NZ", "N7", "OS", "LH", "QR", "RQ", "SK", "SQ", "TK", "UA", "VN", "X3", "YT", "QQ", "ZT" 
			fz = random.randint(1,33)
			fl = flightletters[fz]
			nz = random.randint(1000, 9999)
			nam = (fl + str(nz))
			return nam
