# OOB Layouts Module - Original OOB layout generation
# Version: v001
# Unique Tag: OOB_V001_20250118_1200

module LayoutsModule # one module wrapper

OOB_VERSIONFULL = "v001" # Updated version

class Parametre 
	attr_accessor :m_TypeBundle
	attr_accessor :m_EditableFlag
	attr_accessor :m_UID
	attr_accessor :m_Icone
	attr_accessor :m_Id
	attr_accessor :m_ItemType
	attr_accessor :m_Branche
	attr_accessor :m_SubBranche
	attr_accessor :m_Label
	attr_accessor :m_Check_Value
	attr_accessor :m_Image
	attr_accessor :m_Branch_Opened
	attr_accessor :m_ToolTip
	attr_accessor :m_Value
	def initialize
        @m_Label = @m_Image = ""
    end
end

module BR_GeomTools

def BR_GeomTools.copyFace(face,vec,dist,ents,mater)
	ov=[]
	vec.length = dist if dist != 0
	face.outer_loop.vertices.each do |v|
		if dist != 0
			ov.push(v.position.offset(vec))
		else
		  ov.push(v.position)
		end
	end
	  
	outer_face = ents.add_face ov
	  
	inner_faces = []
	if face.loops.length > 1
		il = face.loops
		il.shift
		il.each do |loop|
		  ov=[]
		  loop.vertices.each do |v|
			if dist != 0
			  ov.push(v.position.offset(vec))
			  else
			  ov.push(v.position)
			end
		  end
		  inner_face = ents.add_face ov
		  inner_faces.push(inner_face)
		end
		inner_faces.each do |f|
		  f.erase!
		end
	end
	outer_face.material = mater
	return outer_face
end

class FacePosition
	attr_accessor :m_Face
	attr_accessor :m_Matrice
	def initialize
    end
end

def  BR_GeomTools.getLongestEdge(face)
	oloop = face.outer_loop
	lmax = 0.0
	edgemax = nil
	oloop.edges.each {|edge|
	if(edge.length > lmax)
		lmax = edge.length
		edgemax = edge
	end
	}
	return edgemax
end

def  BR_GeomTools.getMeanPoint(verticelist)
	xm = 0.0
	ym = 0.0
	zm = 0.0
	
	verticelist.each{|vertex|
		xm += vertex.position[0]
		ym += vertex.position[1]
		zm += vertex.position[2]
	}
	if(verticelist.size() > 0)
		meanPt = Geom::Point3d.new xm/verticelist.size(), ym/verticelist.size(), zm/verticelist.size()
		return meanPt
	end
end

def BR_GeomTools.getListOfFaces(elt, matrice, tabFaces)
	if (elt == nil)
		return
	end
	
	if (elt.class == Sketchup::Selection)
		elt.each do |ent|
			BR_GeomTools.getListOfFaces(ent, matrice, tabFaces)
		end
	end
	
	if (elt.class == Sketchup::Face)
		newFace = FacePosition.new
		newFace.m_Face = elt
		newFace.m_Matrice = matrice
		tabFaces.push newFace
	end
	
	if ((elt.class == Sketchup::Group))
		matricegroup = elt.transformation
		
		if(matricegroup != nil)
			newmat = matrice*matricegroup
		else
			newmat = matrice
		end
		
		elt.entities.each do |ent|
				BR_GeomTools.getListOfFaces(ent, newmat, tabFaces)
		end	
	end
	
	if( (elt.class == Sketchup::ComponentInstance))
		defin = elt.definition
		matriceinst = elt.transformation
		
		if(matriceinst != nil)
			newmat = matrice*matriceinst
		else
			newmat = matrice
		end
		
	 	defin.entities.each do |ent|
			BR_GeomTools.getListOfFaces(ent, newmat, tabFaces)
		end
	end
end
	
end

module 

	@@OOBpluginRep = 'Plugins/-layouts/'
	@@OOB_VERSION = "OOB v001 [TAG: OOB_V001_20250118_1200]"
	
	@@f_epaisseurBardage  = 0.02
	@@f_hauteurBardage = 1.0
	@@f_longueurBardage = 4.5
	
	@@f_tabLongueurBardage = [] 
	@@f_tabLongueurBardageString = ""
	@@f_tabHauteurBardage = [] 
	@@f_tabHauteurBardageString = ""
	
	@@f_randomlongueurBardage = 0.0
	@@f_randomhauteurBardage = 0.0
	@@f_randomepaisseurBardage = 0.0
	@@f_randomColor = 0.0
	
	@@f_layeroffset = 0.0
	@@f_heightoffset = 0.0
	@@f_lengthoffset = 0.0
	@@s_presetname = ""
	
	@@f_jointLongueur = 0.005
	@@f_jointLargeur = 0.005
	@@f_jointProfondeur = 0.005
	@@f_decalageRangees = 1.50
	@@b_jointperdu = "false"
	
	@@s_colorList = "-1|-2"
	@@s_colorname = "-1"
	@@i_startpoint = 1
	@@i_nbrandomColors = 10

	def .setLayer(layername, elt)
		model = Sketchup.active_model
		layers = model.layers
		
		newOOBlayer = layers.add layername
		
		if(layername == "-init")
			newOOBlayer.visible = false
		end
		
		if(elt != Sketchup.active_model)
			newlayer = elt.layer = newOOBlayer
		end
	end

	def .createMaterials (colorName, randomColor, nbColors)
		tabColors = Array.new
		model = Sketchup.active_model
		materials = model.materials
		m = nil
		
		if(materials[colorName]) 
			m = materials[colorName]
		end
		
		currentmat = Sketchup.active_model.materials.current
		if(currentmat)
			if(currentmat.display_name == colorName)
				m = currentmat
			end
		end
		
		if(m == nil)
			red = 122
			green =  122
			blue = 122
			alpha = 255
			
			splittab = colorName.split(',')
			if(splittab.size >= 3)
				red   = splittab[0].to_i
				green = splittab[1].to_i
				blue  = splittab[2].to_i
				colorName = red.to_s+green.to_s+blue.to_s
			end
			if(splittab.size == 4)
				alpha = splittab[3].to_i
			end
			
			icolor = Sketchup::Color.new(red,green, blue)
			icolor.alpha = alpha
			m = materials.add colorName
			m.color = icolor
		end
		
		tabColors << m
		
		if(randomColor != 0.0)
			initColor =  m.color
			initR = initColor.red
			initG = initColor.green
			initB = initColor.blue
			initAlpha  = initColor.alpha
			initName = m.name
			
			for i in 0 .. (nbColors - 2)
				randomvalueC = ((2.0*rand())-1.0)
				
				newred = Integer(initR+ 128.0*randomvalueC*randomColor)
				newred = 0 if(newred < 0)
				newred = 255 if(newred > 255)
				
				newgreen = Integer(initG+ 128.0*randomvalueC*randomColor)
				newgreen = 0 if(newgreen < 0)
				newgreen = 255 if(newgreen > 255)
				
				newblue = Integer(initB+ 128.0*randomvalueC*randomColor)
				newblue = 0 if(newblue < 0)
				newblue = 255 if(newblue > 255)
				
				icolor = Sketchup::Color.new(newred, newgreen, newblue)
				icolor.alpha = initAlpha
				newcolorName = "#{initName}#{i}"
		
				newm = nil
				if(materials[newcolorName]) 
					newm = materials[newcolorName]
				else
					newm = materials.add newcolorName
				end
				newm.colorize_type = m.colorize_type
				newm.color = icolor
				
				tabColors << newm
			end
		end
		
		return tabColors
	end	
	
	def .AddFace(posx,posy, lengthx, lengthy, matrice, entities)
		points = []
		points[0] = Geom::Point3d.new(posx,posy,0)
		points[1] = Geom::Point3d.new(posx + lengthx,posy,0)
		points[2] = Geom::Point3d.new(posx + lengthx,posy + lengthy,0)
		points[3] = Geom::Point3d.new(posx,posy + lengthy,0)
			
		pointsT = []
		pointsT[0] = points[0].transform! matrice
		pointsT[1] = points[1].transform! matrice
		pointsT[2] = points[2].transform! matrice
		pointsT[3] = points[3].transform! matrice
				
		edges = []
		edges0 = entities.add_edges pointsT[0], pointsT[1]
		edges1 = entities.add_edges pointsT[1], pointsT[2]
		edges2 = entities.add_edges pointsT[2], pointsT[3]
		edges3 = entities.add_edges pointsT[3], pointsT[0]
		newface = entities.add_face pointsT[0], pointsT[1], pointsT[2], pointsT[3]
		
		return newface
	end
	
	def .GetNextValue(f_tabLlongueurBardage, lengthIndexInTab,f_randomlongueurBardage)
		result = 0.0
		if(f_randomlongueurBardage == 0.0)
			lengthIndexInTab = 0 if(lengthIndexInTab >= f_tabLlongueurBardage.length)
			result = f_tabLlongueurBardage[lengthIndexInTab].to_f
			lengthIndexInTab = lengthIndexInTab + 1
		else
			max = f_tabLlongueurBardage.length
			newindex = lengthIndexInTab + (rand()*(max-1)+1).to_i
			newindex = newindex - max if(newindex >= max)
			result = f_tabLlongueurBardage[newindex].to_f
			lengthIndexInTab = newindex
 		end
		return [result, lengthIndexInTab]
	end
	
	# Simplified OOB layout generation
	def .CalepinageFace(facep, redomode)
		model = Sketchup.active_model
		
		# Unit conversion
		unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
		unitconversion = 1.0/2.54
		tabunitconversion = [1.0,12.0,0.1/2.54,1.0/2.54,100.0/2.54]
		
		if((unit >= 0) and (unit <= 4))  
			unitconversion = tabunitconversion[unit]
		end 
		
		# Convert parameters
		f_longueurBardage = @@f_longueurBardage*unitconversion
		f_hauteurBardage = @@f_hauteurBardage*unitconversion
		f_epaisseurBardage = @@f_epaisseurBardage*unitconversion
		f_jointLongueur = @@f_jointLongueur*unitconversion
		f_jointLargeur = @@f_jointLargeur*unitconversion
		f_decalageRangees = @@f_decalageRangees*unitconversion
		
		# Create main group
		1grp = facep.m_Face.parent.entities.add_group
		1grp.name = "OOB-Layout-v001 [TAG: OOB_V001_20250118_1200]"
		
		# Create materials
		smaterialsTab = .createMaterials(@@s_colorname, @@f_randomColor, @@i_nbrandomColors)
		smaterial = smaterialsTab[0]
		
		# Get face properties
		normal = facep.m_Face.normal
		normalpositionnee = normal.transform! facep.m_Matrice
		normalpositionnee.normalize!
		
		verticelist = facep.m_Face.vertices
		meanPoint = BR_GeomTools.getMeanPoint(verticelist)
		meanPoint.transform! facep.m_Matrice
		
		longestedge = BR_GeomTools.getLongestEdge(facep.m_Face)
		vectlongest = longestedge.line[1]
		origin = longestedge.start.position
		origin.transform! facep.m_Matrice
		
		# Create coordinate system
		vectX = vectlongest
		vectZ = normalpositionnee
		vectY = vectZ.cross vectX
		
		matface = Geom::Transformation.new(vectX, vectY, vectZ, meanPoint)
		matface.invert!
		
		# Calculate bounds
		lowestransformedpoint = [0, 0, 0]
		highestransformedpoint = [0, 0, 0]
		
		verticelist.each_with_index do |vertex, ind|
			pointt = Geom::Point3d.new vertex
			pointt.transform! facep.m_Matrice
			pointt.transform! matface
			
			if(ind == 0)
				lowestransformedpoint = [pointt[0], pointt[1], pointt[2]]
				highestransformedpoint = [pointt[0], pointt[1], pointt[2]]
			else
				lowestransformedpoint[0] = pointt[0] if pointt[0] < lowestransformedpoint[0]
				lowestransformedpoint[1] = pointt[1] if pointt[1] < lowestransformedpoint[1]
				highestransformedpoint[0] = pointt[0] if pointt[0] > highestransformedpoint[0]
				highestransformedpoint[1] = pointt[1] if pointt[1] > highestransformedpoint[1]
			end
		end
		
		lowestvertex = Geom::Point3d.new lowestransformedpoint
		lowestvertex.transform! matface.inverse
		lowestvertex.transform! facep.m_Matrice.inverse
		
		lowestPoint = Geom::Point3d.new lowestvertex
		matfacecorner = Geom::Transformation.new(vectX, vectY, vectZ, lowestPoint)
		
		# Create layout group
		@newgroup = model.entities.add_group
		@newgroup.name = "OOB Cladding v001"
		
		# Calculate dimensions
		posxmax = highestransformedpoint[0] - lowestransformedpoint[0]
		posymax = highestransformedpoint[1] - lowestransformedpoint[1]
		
		# Generate pattern
		posx = 0.0
		posy = 0.0
		decalagex = 0.0
		
		while(posy < posymax)
			while(posx < posxmax)
				# Create face element
				newface = .AddFace(posx, posy, f_longueurBardage, f_hauteurBardage, matfacecorner, @newgroup.entities)
				
				# Apply material
				mat = smaterialsTab[0]
				if(smaterialsTab.length > 1)
					indexMat = Integer((smaterialsTab.length)*rand())
					indexMat = smaterialsTab.length-1 if(indexMat >= smaterialsTab.length)
					mat = smaterialsTab[indexMat]
				end
				
				newface.material = mat
				newface.back_material = mat
				
				posx = posx + f_longueurBardage + f_jointLongueur
			end
			
			# Next row
			decalagex = decalagex + f_decalageRangees 
			if(decalagex > f_longueurBardage)
				decalagex = decalagex - f_longueurBardage - f_jointLongueur
			end
			
			posy = posy + f_hauteurBardage + f_jointLargeur
			posx = decalagex
		end
		
		# Add to main group
		1grp.entities.add_instance(@newgroup.definition, @newgroup.transformation)
		@newgroup.erase!
		
		# Set attributes
		1grp.set_attribute "", "version", "v001"
		1grp.set_attribute "", "tag", "OOB_V001_20250118_1200"
		
		puts "✅ OOB v001 loaded — ID: OOB_V001_20250118_1200"
		puts "OOB Layout v001 [TAG: OOB_V001_20250118_1200]: Pattern generation complete"
		
		return 1
	end
	
	# Show configuration dialog
	def .show_configuration_dialog
		model = Sketchup.active_model
		selection = model.selection
		
		if selection.empty?
			UI.messagebox("Please select a face to apply the OOB Layout to!")
			return
		end
		
		# Find first face in selection
		face = nil
		selection.each do |entity|
			if entity.is_a?(Sketchup::Face)
				face = entity
				break
			end
		end
		
		unless face
			UI.messagebox("Please select a face to apply the OOB Layout to!")
			return
		end
		
		# Get unit name for display
		unit_type_raw = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
		unit_name = case unit_type_raw
					when 0 then "in"
					when 1 then "ft"
					when 2 then "mm"
					when 3 then "cm"
					when 4 then "m"
					else "cm"
					end
		
		# Configuration dialog
		prompts = [
			"Length (#{unit_name}):",
			"Height (#{unit_name}):",
			"Thickness (#{unit_name}):",
			"Joint Length (#{unit_name}):",
			"Joint Width (#{unit_name}):",
			"Row Offset (#{unit_name}):",
			"Material Name:"
		]
		
		defaults = [
			"4.5",
			"1.0",
			"0.02",
			"0.005",
			"0.005",
			"1.5",
			"OOB-Material"
		]
		
		input = UI.inputbox(prompts, defaults, "OOB Layouts v001 [TAG: OOB_V001_20250118_1200]")
		
		return unless input
		
		# Parse inputs
		@@f_longueurBardage = input[0].to_f
		@@f_hauteurBardage = input[1].to_f
		@@f_epaisseurBardage = input[2].to_f
		@@f_jointLongueur = input[3].to_f
		@@f_jointLargeur = input[4].to_f
		@@f_decalageRangees = input[5].to_f
		@@s_colorname = input[6]
		
		# Create face position object
		face_position = BR_GeomTools::FacePosition.new
		face_position.m_Face = face
		face_position.m_Matrice = Geom::Transformation.new
		
		# Generate layout
		model.start_operation("OOB Layout v001 [TAG: OOB_V001_20250118_1200]", true)
		result = .CalepinageFace(face_position, 0)
		model.commit_operation
		
		puts "OOB Layout v001 [TAG: OOB_V001_20250118_1200]: Layout generation #{result ? 'successful' : 'failed'}"
	end
	
end

end

# Add menu item
unless file_loaded?(__FILE__)
	extensions_menu = UI.menu("Extensions")
	extensions_menu.add_item("OOB Layouts v001 [TAG: OOB_V001_20250118_1200]") { 
		LayoutsModule::.show_configuration_dialog 
	}
	file_loaded(__FILE__)
end

puts "✅ OOB v001 loaded — ID: OOB_V001_20250118_1200"
puts "OOB LAYOUTS LOADED - Version: #{LayoutsModule::OOB_VERSIONFULL}"
puts "   Original OOB layout generation with advanced cladding patterns"
puts "   Multi-unit support and material randomization"
puts "   Staggered row patterns and joint controls"