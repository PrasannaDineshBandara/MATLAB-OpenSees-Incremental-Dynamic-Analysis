# Numerical model developed by Prasanna Dinesh Bandara and Dr. Christoforos Dimopoulos.
# For details of the experimental setup and testing protocol, refer to Han et al. (2007).
# Han, S.W., Kim, W.T. and Foutch, D.A., 2007. Seismic behavior of HSS bracing members according to width–thickness-
# -ratio under symmetric cyclic loading. Journal of Structural Engineering, 133(2), pp.264-273.

wipe all
model BasicBuilder -ndm 3 -ndf 6

set dataDir Recorders;			
file mkdir $dataDir; 

# -------------------------------------------------------------------------------
# Inputs for IDA analysis

set scaleFactor [lindex $argv 0]
set groundMotionX [lindex $argv 1]
set groundMotionZ [lindex $argv 2]
set gmScaleFactorX [lindex $argv 3]
set gmScaleFactorZ [lindex $argv 4]

set pathX 10;
set pathZ 11;

set IDloadTagX 400;
set IDloadTagZ 401;

set g 9.80665; 

# ------------------------------------------------------------------------------
set GMfact $scaleFactor; # for recorders only
# ------------------------------------------------------------------------------

set GMX $groundMotionX;
set GMZ $groundMotionZ;
# LOG ------------------------------------------------------

logFile "Log-${GMX}-SF$scaleFactor.log"

puts "Ground Motion X: $GMX"
puts "Ground Motion Z: $GMZ"
puts "Scale Factor: $scaleFactor"
puts "GM Scale Factor X: $gmScaleFactorX"
puts "GM Scale Factor Z: $gmScaleFactorZ"

# -------------------------------------------------------------------------------

# -------------------------------------------------------------------------------
# Define material properties
set fy 399000.0     ;# Yield strength in kN/m2 A500 Grade B
set E 197000000;

# Define section geometry
set b 0.1          ;# Width of the section in meters
set h 0.1          ;# Height of the section in meters
set t 0.006        ;# Thickness of the section in meters

set r 0.0379; # radius of gyration 
set L 3.6114; # # Define the brace length

# Define section properties 
set A [expr 2163*pow(0.001,2)] ; # Calculate cross-sectional area A
set J  [expr 514.14*1e-8]; # Torsional constant 

# ------------------------------------------------------------------

# Define section geometry (for fiber model)
set secID 1;
set matID_Br 2;

# Define Geometric Transformation
# Refer to https://opensees.berkeley.edu/wiki/index.php?title=Corotational_Transformation
geomTransf Corotational 1 0 0 1;

# # Proc: SHSsection
# Refer to # https://opensees.berkeley.edu/wiki/index.php/Discovering_OpenSees_--_Modeling_SCB_frames_using_beam-column_elements
source HSSsection3D.tcl

# Define a uniaxial material for steel 
# refer to https://opensees.berkeley.edu/wiki/index.php/Steel02_Material_--_Giuffr%C3%A9-Menegotto-Pinto_Model_with_Isotropic_Strain_Hardening
uniaxialMaterial Steel02 $matID_Br $fy $E 0.008 22.0 0.925 0.25 0.03 1.0 0.02 1.0 0;

set nfdw       5;    
set nftw       4;    
set nfbf       5;    
set nftf       4; 

set E01   0.078;
set m    -0.3;
set min  -0.17;
set max   0.17; 

set ip 5;

set matID_fatBrace 101;
uniaxialMaterial Fatigue $matID_fatBrace $matID_Br -E0  $E01  -m  $m -min  $min -max  $max 
HSSsection3D  $secID $matID_fatBrace [expr $secID * 100] $h $b $t $nfdw $nftw $nfbf $nftf $J $E;  

# Define nodes 
node 1 0 0 0
node 2 [expr $L+0.01] 0 0

# Apply imperfection to the brace in the y-axis
set initialCamber [expr 0.001*$L]  ; # 0.1% initial camber
node 3 [expr 0.01+($L/2.0)] $initialCamber 0

node 4 0.01 0 0
node 5 [expr $L+0.01] 0 0 
node 6 0.01 0 0;
node 7 [expr $L+0.02] 0 0

# Fix node 1 in all degrees of freedom (3 translations and 3 rotations)
fix 1 1 1 1 1 1 1

# Node 2 free in the x-direction (for axial displacement), fixed in y and z directions
fix 7 0 1 1 1 1 1

# materal properties for pin connections 
set flexible 12;
uniaxialMaterial Elastic $flexible 2E-8;
set stiff 13;
uniaxialMaterial Elastic $stiff 2E+8;

element zeroLength 6001 6 4 -mat $stiff $stiff $stiff $stiff $flexible $flexible -dir 1 2 3 4 5 6 -orient 1 0 0  0 0 1 
element zeroLength 6002 5 2 -mat $stiff $stiff $stiff $stiff $flexible $flexible -dir 1 2 3 4 5 6 -orient 1 0 0  0 0 1
# ------------------------------------------------------------------------------

element nonlinearBeamColumn 1 4 3 $ip $secID 1;
element nonlinearBeamColumn 2 3 5 $ip $secID 1;

element elasticBeamColumn 3 1 6 $secID 1;
element elasticBeamColumn 4 2 7 $secID 1;

# Apply a small fraction of the total load to the imperfection nodes before the main load.
# Nonlinear solver might not “choose” the correct buckling mode, especially for symmetric structures.
# Applying a small load fraction at the imperfection node mimics the physical effect of the initial curvature.

set Wpl [expr (pow($h,2)*($b)-pow(($h-2*$t),2)*($b-2*$t))/4]
set Mpl [expr $Wpl*$fy]

set impL   [expr $Mpl*0.001]; #0.10]; #0.24;

		pattern Plain 199 Linear {
			load 3 0.0 $impL 0.0 0.0 0.0 0.0;	
		}

mass 3 1.0 1.0 1.0 0.0 0.0 0.0
mass 5 1.0 1.0 1.0 0.0 0.0 0.0

# Eigen value analysis ------------------------------------------------------
#set pi [expr acos(-1.0)] ;
#set nEigenI 1;		# mode 1
#set nEigenJ 20;		# mode 10
#set lambdaN [eigen [expr $nEigenJ]];			# eigenvalue analysis for nEigenJ modes
#set lambdaI [lindex $lambdaN [expr $nEigenI-1]]; 		# eigenvalue mode i
#set lambdaJ [lindex $lambdaN [expr $nEigenJ-1]]; 	# eigenvalue mode j

set lambdaI  4.293800e+00 
set lambdaJ  2.145697e+02

# Gravity-analysis parameters -----------------------------------------------
set Tol 1.0e-8;			
constraints Transformation;
numberer RCM;
system UmfPack;
test EnergyIncr $Tol 6 ;
algorithm Newton;
set NstepGravity 10;
set DGravity [expr 1./$NstepGravity];
integrator LoadControl $DGravity;
analysis Static;
analyze 10;

loadConst -time 0.0

#---------------------------------------------------------------------------------------------------------------------------------------------------
# source in procedures
# Refer to # https://opensees.berkeley.edu/wiki/index.php/Discovering_OpenSees_--_Modeling_SCB_frames_using_beam-column_elements
source ReadSMDfile.tcl;		
#----------------------------------------------------------------------------------------------------------------------------------------------

# RAYLEIGH damping parameters 
set pi [expr acos(-1.0)] ;

set xDamp 0.05;
set MpropSwitch 1.0;
set KcurrSwitch 1.0;
set KcommSwitch 0.0;
set KinitSwitch 0.0;

set omegaI [expr sqrt($lambdaI)]; 
set omegaJ [expr sqrt($lambdaJ)]; 

set alphaM [expr $MpropSwitch*$xDamp*(2*$omegaI*$omegaJ)/($omegaI+$omegaJ)];	# M-prop. damping; D = alphaM*M
set betaKcurr [expr $KcurrSwitch*2.*$xDamp/($omegaI+$omegaJ)];         		# current-K;      +beatKcurr*KCurrent
set betaKcomm [expr $KcommSwitch*2.*$xDamp/($omegaI+$omegaJ)];   		# last-committed K;   +betaKcomm*KlastCommitt
set betaKinit [expr $KinitSwitch*2.*$xDamp/($omegaI+$omegaJ)];         			# initial-K;     +beatKinit*Kini

# performanalysis
# X direction
set inFileX $GMX.at2
set outFileX $GMX.g3
ReadSMDFile $inFileX $outFileX dt nPtX;        # call procedure to convert the X ground-motion file

# Z direction
set inFileZ $GMZ.at2
set outFileZ $GMZ.g3
ReadSMDFile $inFileZ $outFileZ dt nPtZ;        # call procedure to convert the Z ground-motion file

timeSeries Path $pathX -dt $dt -filePath $outFileX -factor [expr $g*$scaleFactor*$gmScaleFactorX];
timeSeries Path $pathZ -dt $dt -filePath $outFileZ -factor [expr $g*$scaleFactor*$gmScaleFactorZ];

# set up ground-motion-analysis parameters
set DtAnalysis    [expr $dt*0.5];
set TmaxAnalysis  [expr $dt*max($nPtX,$nPtZ)];   # use the longer of the two ground motions
#----------------------------------------------------------------------------------------------------------------------------

# LOG ------------------------------------------------------
puts "Time Step: $dt"
puts "Number of Points X and Z: $nPtX $nPtZ"
puts "Total Analysis Time: $TmaxAnalysis"
puts "lambdaI and lambdaJ: $lambdaI $lambdaJ"
puts "omegaI and omegaJ: $omegaI $omegaJ"

puts "RAYLEIGH Damping Parameters:"
puts "  alphaM: $alphaM"
puts "  betaKcurr: $betaKcurr"
puts "  betaKcomm: $betaKcomm"
puts "  betaKinit: $betaKinit"
# LOG ------------------------------------------------------

wipeAnalysis

set Tol 1.0E-6

set Nsteps [expr int($TmaxAnalysis/$DtAnalysis)];

pattern UniformExcitation $IDloadTagX 1 -accel $pathX;    # create Uniform excitation for X direction
pattern UniformExcitation $IDloadTagZ 3 -accel $pathZ;    # create Uniform excitation for Z direction

    constraints  Transformation; 
	numberer RCM;
	system UmfPack; 
    test NormDispIncr 1.0e-5 10  0   0;
    algorithm   NewtonLineSearch  -type Bisection     -tol 0.8   -maxIter    100       -minEta  +1.000000E-001  -maxEta  +1.000000E+001; 
    integrator   Newmark  +5.000000E-001  +2.500000E-001;
    rayleigh $alphaM $betaKcurr $betaKinit $betaKcomm; 				
	analysis Transient; 
 
# Recorders ----------------------------------------------------------------------------------------------------
recorder Node -file "$dataDir/displacement-${GMX}-SF$scaleFactor.out" -time -node 7 -dof 1 disp; 

set begin [clock clicks -milliseconds] 

set ok 0;
set t 0;
set startTime [clock clicks -milliseconds];
set finalt [expr [getTime]+ $TmaxAnalysis];

if {[catch {file delete -force MaxDrift-${GMX}_${GMZ}-SF${scaleFactor}.out} error]} {
    puts "Error deleting file: $error"
} else {
    puts "File 'MaxDrift-${GMX}_${GMZ}-SF${scaleFactor}.out' has been deleted or did not exist."
}

set consecutiveSuccesses 0;

while {$ok == 0 && $t <= $finalt} {	

set finishTime   [clock clicks -milliseconds];
set timeSeconds  [expr ($finishTime-$startTime)/1000];
set timeMinutes  [expr ($timeSeconds/60)];
set timeHours    [expr ($timeSeconds/3600)];
set timeMinutes  [expr ($timeMinutes - $timeHours*60)];
set timeSeconds  [expr ($timeSeconds - $timeMinutes*60 - $timeHours*3600)];  

#set progress [expr $t/$TmaxAnalysis * 100]
    set progress [expr $t/$TmaxAnalysis * 100]
        puts [format "Progress: %.2f%% (Time: %.3f s, Duration: %.3f s) RunningTime $timeHours:$timeMinutes:$timeSeconds (Hours:Minutes:Seconds)" $progress $t $finalt]
 
  set ok [analyze 1 $DtAnalysis]
  set t [getTime]  	

    # Adaptive time stepping - reduce time if analysis struggle to converge
    if {$ok == 0} {
        set consecutiveSuccesses [expr {$consecutiveSuccesses + 1}]
        if {$consecutiveSuccesses > 10 && $DtAnalysis < $dt} {
            set DtAnalysis [expr min($dt, $DtAnalysis * 1.0)]
            set consecutiveSuccesses 0
        }
    } else {
        set consecutiveSuccesses 0
        set DtAnalysis [expr $DtAnalysis * 0.25]
    }

set FloordispIX 0.0;
set FloordispIZ 0.0;
set ik 1
set IDRlim 0.15; #0.00053; #0.0053;

if {$ok != 0} {
		puts "Divide time step by 2 ...";
		set ok [analyze 100 [expr $DtAnalysis/2.0]]
		};
		
		if {$ok != 0} {
		puts "Divide time step by 5 ...";
		set ok [analyze 50 [expr $DtAnalysis/5.0]]
		};
		
		if {$ok != 0} {
		puts "Divide time step by 10 ..";
		set ok [analyze 10 [expr $DtAnalysis/10.0]]
		};
		
		if {$ok != 0} {
		puts "Divide time step by 20 ..";
		set ok [analyze 10 [expr $DtAnalysis/20.0]]
		};
		
		if {$ok != 0} {
		puts "Divide time step by 50 ..";
		set ok [analyze 10 [expr $DtAnalysis/50.0]]
		};
		
		if {$ok != 0} {
		puts "Divide time step by 100 ...";
		set ok [analyze 1 [expr $DtAnalysis/100.0]]
		};
		
		if {$ok != 0} {
		puts "Divide time step by 150 ...";
		set ok [analyze 1 [expr $DtAnalysis/150.0]]
		};
		
		if {$ok != 0} {
		puts "Divide time step by 200 ...";
		set ok [analyze 1 [expr $DtAnalysis/200.0]]
		
		};
		if {$ok != 0} {
		puts "Divide time step by 300 ...";
		set ok [analyze 1 [expr $DtAnalysis/300.0]]
		};
		
		if {$ok != 0} {
		puts "Divide time step by 400 ...";
		set ok [analyze 1 [expr $DtAnalysis/400.0]]
		};
		
		if {$ok != 0} {
		puts "Divide time step by 500 ...";
		set ok [analyze 1 [expr $DtAnalysis/500.0]]
		};
		
        if {$ok != 0} {
 		puts "Divide time step by 1000 ...";
 		set ok [analyze 1 [expr $DtAnalysis/1000.0]]
 		};
		
		if {$ok != 0} {
 		puts "Divide time step by 2000 ...";
 		set ok [analyze 1 [expr $DtAnalysis/2000.0]]
 		};
        		
        if {$ok != 0} {
        set convStrategies {
            {"Divide time step by 2" {set tempDt [expr $DtAnalysis/2.0]}}
            {"Divide time step by 10" {set tempDt [expr $DtAnalysis/10.0]}}
            {"Newton with Line Search (Bisection)" {
                algorithm NewtonLineSearch -type Bisection -tol 0.8 -maxIter 50 -minEta 0.1 -maxEta 10.0
                set tempDt $DtAnalysis
            }}
            {"Newton with Line Search (Secant)" {
                algorithm NewtonLineSearch -type Secant -tol 0.8 -maxIter 50 -minEta 0.1 -maxEta 10.0
                set tempDt $DtAnalysis
            }}
            {"Modified Newton" {
                algorithm ModifiedNewton
                set tempDt $DtAnalysis
            }}
            {"Broyden" {
                algorithm Broyden 8
                set tempDt $DtAnalysis
            }}
        }

        foreach strategy $convStrategies {
            set strategyName [lindex $strategy 0]
            set strategyCommand [lindex $strategy 1]

            puts "Trying $strategyName..."
            eval $strategyCommand
            set ok [analyze 1 $tempDt]

            if {$ok == 0} {
                puts "$strategyName succeeded."
            } else {
                puts "$strategyName failed."
                algorithm KrylovNewton  ; # Reset to default algorithm
            }
        }

        # If all strategies fail, try with extremely small time step
        if {$ok != 0} {
            puts "Trying with extremely small time step..."
            set ok [analyze 1 [expr $DtAnalysis/1000.0]]
        }
    }
        
        set currentTime [getTime]
        set DtAnalysis [expr $dt*1.0]
}

if {$ok == 0} {
    puts "Analysis completed successfully at $t"
} else {
    puts "Analysis failed to converge at t = $t"
}

wipe;



















