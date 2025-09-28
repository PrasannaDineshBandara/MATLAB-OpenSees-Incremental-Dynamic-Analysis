############################################################################################
# HSSsection3D.tcl
#
# This routine creates a fiber section and aggregates torsion to it: AISC standard square HSS section 
# 
    #             
    #              /\  y ;
    #               |
    #               |
    #               |
    #               |
    #    <-----------
    #    z

# Variables
	# secID = section ID number
	# matID = material ID number
	# matTorsion = torsion material ID number 
	# d  	= nominal depth	
	# t		= tube tickness
	# nfdy 	= number of fibers along depth that goes along local y axis 
	# nfty 	= number of fibers along thickness that goes along local y axis
	# nfdz 	= number of fibers along depth that goes along local z axis
	# nftz 	= number of fibers along thickness that goes along local z axis
	 
############################################################################################

############################################################################################

proc HSSsection3D { secID matID matTorsion h b t nfdy nfty nfdz nftz J E} {

	set dw [expr $h - 2 * $t]
	set y1 [expr -$h/2]
	set y2 [expr -$dw/2]
	set y3 [expr  $dw/2]
	set y4 [expr  $h/2]

	set db [expr $b - 2 * $t]
	set z1 [expr -$b/2]
	set z2 [expr -$db/2]
	set z3 [expr  $db/2]
	set z4 [expr  $b/2]
	
	set secTag [expr $secID + 1000]

	set Es  $E; #modulus of elasticity of steel
	set nu 0.25; 	# Poisson ratio for steel
	set G 	[expr $Es/2.0/(1+$nu)]; # shear modulus
#	set do 	[expr $d-$t]; 			# median depth
#	set J	[expr $do**3*$t]; #0.00002851185 		# torsional constant   
	set GJ 	[expr $G*$J]; #[expr $G*$J]; 0.00002851185 			# torsional stiffness   

#     set GJ 1E+10;
      
#	section fiberSec  $secID -GJ $GJ  
	section fiberSec  $secTag -GJ $GJ  {
   		#                     nfIJ  nfJK    yI  zI    yJ  zJ    yK  zK    yL  zL
   		patch quadr  $matID  $nftz $nfdy   $y2 $z4   $y2 $z3   $y3 $z3   $y3 $z4
   		patch quadr  $matID  $nftz $nfdy   $y2 $z2   $y2 $z1   $y3 $z1   $y3 $z2
   		patch quadr  $matID  $nfdz $nfty   $y1 $z4   $y1 $z1   $y2 $z1   $y2 $z4
   		patch quadr  $matID  $nfdz $nfty   $y3 $z4   $y3 $z1   $y4 $z1   $y4 $z4
	}
	
	# assign torsional Stiffness (for 3D Model)

	uniaxialMaterial Elastic $matTorsion $GJ;					# define elastic torsional stiffness
	section Aggregator $secID $matTorsion T -section $secTag;	# combine section properties
}
