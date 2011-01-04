"""
Score calculation ans such stuff
Copyright (C) 2010  Julian Wienand

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <http://www.gnu.org/licenses/>
"""

done = 0
failed = 0
ptime = 0

class score():
	
	def __init__(self):
		self.done = 0
		self.failed = 0
		self.ptime = 0
		
		self.doit = True
		self.points_done = 100
		self.points_failed = 150
		self.second_point = 0.1
		self.gold_time = 300

	
 
	def calc(self):
		if (self.doit == True):	
			score = int(self.done) * self.points_done - int(self.failed) * self.points_failed
			timebonus = 300 - (self.ptime * self.second_point)
			score = score + timebonus
			return score
