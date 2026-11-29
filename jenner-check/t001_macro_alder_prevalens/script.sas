/* Adapted from "Resultatberäkning 04_22_Nat.sas": proc format, the Gotland weight step,
   and the %alder prevalence/confidence-interval macro, unchanged, run on a small mock
   dataset (the real NAT data and the %include'd dikotomisering script are external). */

data nat;
  call streaminit(7);
  do argang = 2021, 2022;
    do i = 1 to 20;
      kon = 1 + mod(i, 2);
      alder = 16 + mod(i*7, 60);
      ald4 = 1 + (alder >= 30) + (alder >= 45) + (alder >= 65);
      kalvikt = round(0.6 + mod(i*3, 7)/5, 0.01);
      kalvikt_got = round(kalvikt * 1.1, 0.01);
      godhals = (mod(i*5, 4) ne 0);
      output;
    end;
  end;
  drop i;
run;

proc format;
  value KonFmt (multilabel)
  1='Män'
  2='Kvinnor'
  1-2='Samtliga';
run;

options missing=' ';

data nat1 ;
set nat;
  if argang ge 2022 then kalviktg=kalvikt_got;
  if argang = 2021 then kalviktg=kalvikt;
  if (argang ge 2009 and argang lt 2021) then kalviktg=kalvikt_got;
  if argang lt 2009 then kalviktg=kalvikt;
run;

data nat2;
  set nat1;
run;

%macro nat(var =);

  %macro alder (villkor=, namn=) ;

	data a; 
    set nat2 (keep = kon kalvikt kalvikt argang alder ald4 &VAR.);
      where  kalvikt ne . &VILLKOR   ; 
    run;

    proc summary data=a nway;
      class argang;      
      class kon  / mlf;
	 
      format kon konfmt.;
      weight kalvikt; 
      output out=a1(drop=_type_ _freq_  ) mean(&VAR)=&VAR  n(&VAR)=n ;  
    run;
    data &NAMN;
      set a1 ;
	  format var $30.;
	  length var $30.;
      PREVALENS=(&VAR*100);

      KI=1.96*SQRT((PREVALENS*(100-PREVALENS))/n);
      LCL=(PREVALENS-KI);
	  if . < LCL < 0 then LCL = 0;
      UCL=(PREVALENS+KI);
      var="&NAMN.&VAR.";
    run;

    proc sort data=&NAMN; by descending argang;  run;

	%put variabel=&VAR.;

  %Mend alder;

  %alder(VILLKOR=and 16 <= alder < 85, NAMN=total_16_84 );
  %alder(VILLKOR=and ald4=1, NAMN=ar_16_29);
  %alder(VILLKOR=and ald4=2, NAMN=ar_30_44);

  proc print data=total_16_84; run;
  proc print data=ar_16_29; run;

%Mend nat;

%nat(var = godhals);
