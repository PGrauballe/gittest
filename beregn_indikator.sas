/* Denne macro udtrækker, summere og beregner nøgletallene et efter et  */
/* og danner tabellen reptab til rapportering                           */
/* Programmet bruges som beregningsmotor til at danne LIS forside,      */
/* Drill side og grafik rapporter                                       */
/* december 2008, SDKJDL, Initial codning                               */
/*
[09/02/2010:SDKBBS, tilføjet en ekstra whrbetingelse i data.temp hvor detail_kol skal være forskellige fra en
         hvilket vil sige at det ikke er en kolonne der kun anvendes i detailrapportering] 
[14/02/2010:SDKBBS, Hvis det er indikatorer vedr. økonom skal indikatorne beregnes på en speciel måde (kun data for sidst valgte periode medtages] 
[06/08/2010:SDKJBK, Tilrettet macro koeres_fra_graf og koden lige efterfølgende for at undgå STP fejl] 
[23/08/2010:SDKJBK, Tilrettet så status for indikator 100 (Takststyring i økonomi) beregnes særskilt - tilrettet d. 15/9 så der ved missing ikke vises grafik] 
[24/09/2010:SDKBBS, Tilrettet så status for indikatore 4,5,6 implementeres særskilt 
[27/1/2011: SDKBBS, Der er ændret i logik således at der bliver fortaget dynamiske beregninger fra 
         dmhr_gui.indikator_kolonner vedrørende Graf tal (akk tal). Der er indarbejdet følgende: i tabellen indikator_kolonner
         er der udarbejdet 3 nye variable - enheder, sygefrav_timer disse er blevet akk. på periode således at der kan beregnes
         en fravær akk. værdi som bliver beregnet og ikke bare akk. det vil sige har man i graf valgt fra jan-mar og ikke valg
         akk.værdi vil værdierne for de enkelte måneder vises, har man derimod valg akk. værdi vil der fortages en beregning.
         for jan vises jan tal for feb vises antal timer_sygefrav(j+f) /antal enheder (for j+f) i koden er der tilføjes følgende
         i data.temp er der tilføjet en ekstra kolonne som er navngivet speciel_formel som udfyldes ud fra hvad der er angivet i 
         indikator_kolonner under kolonnen: indikator_formel_speciel. Disse beregninger gemmes i en macro(speciel_formel som anvendes
         i følgende datasteps: beregn_lokal og beregn_kommune. Umiddelbar inden indsættes en macro(omr) som angiver om man beregner
         til lokal eller kommune, således at var. navnet vil få det rette prefix]
[14/03/2011:SDKBBS, Hvis der er tale om indikator 3(denne værdi hentes ved hjælp af %HentGenerelVaerdi) udarbejdes der en 
         speciel whrcls_per og ids macro
[16/03/2011:SDKBBS, i dmhr_gui.indikator_dim er der tilføjet en ekstra kolonne (indikator_id_erstat)
         hvor man har mulighed for at få "overskrevet" det oprindelige id med et nyt id ved utræk af data.
         det er hensigsmæssigt hvor man ved forskellige nøgletal kan bruge den samme data. værdien bliver gemt i 
         indkid_erstat som anvendes hvor der afgrænses på data og IKKE hvor der laves opslag i styretabeller. Her
         er det stadig den oprindelige indkid der anvendes
[15/06/2011:SDKJBK, i macroen _speciel_whrcls gemmes de oprindeligt beregnede værdier for organisation og periodeafgrænsning
[11/08/2011:SDKJBK, Specielt for HR personaleforbrug: tilføjelse af månedsdivisor fra styretabel
[01/05/2012:SDKASN, Tilføjet visning af prognosefraværstal i selvstændig linie]
[30/08/2012:SDKBBS, I graffunk. har der været ønske om (fra Lise Rasmussen HR) at vælges der på tværs af år skal der ikke beregnes gennemsnit
					på tværs af år men derimod skal det beregnes pr. år. Dette er gjort ved en ny kode som genereres ud fra tabellen indikator_kolonner
					(kolonne indikator_formel_speciel2), disse værdier gemmes i macroen speciel_formel2. 
[20/11/2012:SDKPEG, Søjlediagram År Til Dato - sygefravær - indk = 1 2 3]
[19/12/2012:SDKBBS, I tilfælde af grafik for indkid =1,2 eller 3 indsættes ekstra datastep til beregning af beregn_lokal, kommune og overniv
					dette gøres for at de akk. værdier bliver korrekte]
[22/01/2013:SDKPEG, Produktionsfejl - rammer loft på max. 65534 tegn i makrovariabel - derfor benyttes makrovar. ids og over_ids ikke længere]
[4/2/2013: SDKPEG, Fejl i Dan_forside_job derfor skal yearflag være sat inden yeartodate-makro kan benyttes - bruges i stp til grafer ]
[18/12/2013: SDKTHJ, Ændring i håndtering af MTU ]
[22/03/2021: Jesper Høgh Bager - KMD, Tilføjet nøgletal med indikator_id 23
[05/05/2021: Jesper Høgh Bager - KMD, Tilføjet nøgletal med indikator_id 50
[10/05/2022: Jesper Høgh Bager - KMD, Nøgletal med indikator_id 23 (corona sygefravær): fjernet resultater, hvis efter februar 2022.

*/

*libname sdkbbs '\\srvesbappsas10\sunddok\BI\HR\HR - Ledelsesoverblik (LOB)\Data\sdkbbs';

%global stp_graf_rapport stp_graf grafik speciel_formel_lok speciel_formel_kom whrcls_RSD_special org_special_list aar speciel_formel2 mtu_aar mtu_first_aar mtu_aar0 mtu_aar1;
*options nomprint nomlogic nosymbolgen ;
options mprint mlogic symbolgen ;

*put torbentesterhr ;

%*assignlibname(foundation,HRbiLOst);
LIBNAME HRbiLOst BASE "!BIData\HR - Ledelsesoverblik (HRLOB)\10. STT";
%LET HOME_DIR=!Rapport\HR\HR - Ledelsesoverblik;

%macro beregn_indikator;
  %global whrbench maximper whterm whtermov;
  %let sum_kol=;
  %let stat_kol=;
  %let beregn_lok=;
  %let beregn_kom=;
  %let num_target_value=.;
  %let target_value=;
  %let nuniq=; 
  %let nuniq_whr=;
  %let length_korr=;
  %let whterm=;
  %let whtermov=;
  %if %upcase(&addClass)=PERIODE %then %let length_korr=length periode $8.;

  %include "&HOME_DIR\dashboards\L1\DanWhbet.sas";

  data temp;
  set HRbiLOst.HR_LOB_STT_indk_kol_target_view(where=(Indikator_ID="&indkid" and detail_kol NOT IN ('1' '0' '3'))) end=slut;
  length sum_kol stat_kol beregn_lok speciel_formel $2000. speciel_formel2 $2000. beregn_kom kol_formater $1000. unik_antal unik_where $100. Indikator_format $30. ;
  retain sum_kol stat_kol beregn_lok speciel_formel speciel_formel2 beregn_kom kol_formater unik_antal unik_where;
  if Indikator_beregnet=0 then do;
     /* Var kolonner i proc means  */
     sum_kol=trim(sum_kol)!!' '!!trim(Indikator_kol);
    /* Statistik kolonner i proc means  */
    stat_kol=trim(stat_kol)!!' '!!trim(Indikator_formel);
    if Indikator_unik_antal^='' then do; 
        unik_antal='count(distinct '!!trim(Indikator_unik_antal)!!') as '!!trim(Indikator_kol); 
        unik_where='and '!!trim(Indikator_kol)!!'^=.';
    end;
  end;
  else if Indikator_beregnet=1 and Indikator_formel ne '' then do; 
       if indikator_format='' then indikator_format='commax12.';
       beregn_lok=trim(beregn_lok)!!trim(Indikator_kol)!!'=strip(put('!!trim(Indikator_formel)!!','!!trim(indikator_format)!!'));'; 
      beregn_kom=trim(beregn_kom)!!'k_'!!trim(Indikator_kol)!!'=strip(put('!!trim(Indikator_formel)!!','!!trim(indikator_format)!!'));'; 
      /* Numerisk lokal resultat kolonne ud fra formel  */
       beregn_lok=trim(beregn_lok)!!'num_'!!trim(Indikator_kol)!!'='!!trim(Indikator_formel)!!';';
      /* Numerisk koncern resultat kolonne ud fra formel  */
       beregn_kom=trim(beregn_kom)!!'num_k_'!!trim(Indikator_kol)!!'='!!trim(Indikator_formel)!!';';

      /* Her indsættes formater på resultat kolonnerne, skal bruges til de programmer der skal vise nummeriske værdier  */
       kol_formater=trim(kol_formater)!!'num_'!!trim(Indikator_kol)!!' '!!trim(indikator_format)!!
                    'num_k_'!!trim(Indikator_kol)!!' '!!trim(indikator_format);

      /* Her dannes numemrisk beregning som kan holdes op mod target og dernæst vise et status tal */
      /* Desuden konverteres alle tal til karakterformat for at de kan vises forskelligt i rapporten  */
      if target_value ne . then do;
       /* Numerisk status ud fra beregnet kolonne - numerisk target værdi  */
       beregn_lok=trim(beregn_lok)!!'num_status=num_'!!trim(Indikator_kol)!!'-num_target_value;';  
       /* Status i karakter format  */
         beregn_lok=trim(beregn_lok)!!'status=strip(put(num_status,'!!trim(indikator_format)!!'));';
       /* Target i karakter format  */
       if target_format='' then target_format='commax12.';
       beregn_lok=trim(beregn_lok)!!'target_value=strip(put(num_target_value,'!!trim(target_format)!!'));';
 
       call symput('num_target_value',strip(put(target_value,best.)));
      end;
  end;

  if indikator_beregnet=1 and indikator_formel_speciel ne '' then
     speciel_formel=trim(speciel_formel)!!strip(Indikator_formel_speciel); 
*der dannes en 2ér da macroen ellers ikke kan håndtere antal tegn;
  if indikator_beregnet=1 and indikator_formel_speciel2 ne '' then
     speciel_formel2=trim(speciel_formel2)!!strip(Indikator_formel_speciel2); 
   

  if stat_kol='' then stat_kol=' sum=';
  if slut then do;
     call symput('sum_kol',sum_kol);
    call symput('stat_kol',stat_kol);
    call symput('beregn_lok',beregn_lok);
    call symput('beregn_kom',beregn_kom);
    call symput('kol_formater',kol_formater);
    call symput('speciel_formel',speciel_formel);
    call symput('speciel_formel2',speciel_formel2);
   

    if unik_antal^='' then do;
          call symput('nuniq',unik_antal);
        call symput('nuniq_whr',unik_where);
    end;
  end;
  run;
run;







  /* Hvis der ikke findes sumkolonner på indikatoren kan den ikke beregnes eller summeres  */
  %if &sum_kol ne %then %do;


  %macro _speciel_whrcls;


  /* Gem de oprindeligt beregnede værdier for organisation og periodeafgrænsning */
  %global ids_orginal
          ids_overniv_orginal
          whrcls_per_orginal
		  aar_original
  ;  
  %if %quote(&ids_orginal) EQ %then %let ids_orginal=&ids;
  %if %quote(&ids_overniv_orginal) EQ %then %let ids_overniv_orginal=&ids_overniv;
  %if %quote(&whrcls_per_orginal) EQ %then %let whrcls_per_orginal=&whrcls_per;
  %if %quote(&aar_original) EQ %then %let aar_original=&aar;

  /* Specielt for HR MTU - find nyeste og næstnyeste år*/
  %if %sysfunc(strip("&indkid_erstat")) EQ "6" or 
      %sysfunc(strip("&indkid_erstat")) EQ "16" or 
      %sysfunc(strip("&indkid_erstat")) EQ "27" or 
      %sysfunc(strip("&indkid_erstat")) EQ "28" %then
  %do;
     proc sql noprint;
        select distinct periode into :mtu_aar separated by ' '
        from &ds;
        select min(periode) into :mtu_first_aar 
        from &ds;
     quit;

     data _null_;
        searchaar="&aar";
        mtu_aar=symget('mtu_aar');
        mtu_aar1=0;
        mtu_aar0=0;
        do while (mtu_aar1=0);
          if index(mtu_aar,searchaar) then 
	     mtu_aar1=searchaar;
          else do;
             if searchaar ge %eval(&mtu_first_aar) then
                searchaar=searchaar-1;
             else 
                mtu_aar1=%eval(&mtu_first_aar);
          end;
        end;
        call symput('mtu_aar1',mtu_aar1);
       
        if mtu_aar1 gt %eval(&mtu_first_aar) then do;
           searchaar=mtu_aar1-1;
           do while (mtu_aar0=0);
             if index(mtu_aar,searchaar) then  
	        mtu_aar0=searchaar;
             else do;
                if searchaar ge %eval(&mtu_first_aar) then 
                   searchaar=searchaar-1;
                else  
                   mtu_aar0=%eval(&mtu_first_aar);
             end;
           end;
        end;
        else 
           mtu_aar0=%eval(&mtu_first_aar)-1; 
        
        indkid=symget('indkid');
        put "Indkid: " indkid; 
        put "MTU AAR: " mtu_aar;
        put "MTU AAR0: " mtu_aar0;
        put "MTU AAR1: " mtu_aar1;
        call symput('mtu_aar0',mtu_aar0);

	if indkid in ("27" "28") then
        do;          
	   call symput('whrcls_per','( periode= '!!quote(put(mtu_aar1,4.))!!')');
        end;
	else do;
           if indkid IN ("16" "29") then
           do;          
	     call symput('whrcls_per','( periode= '!!quote(put(mtu_aar0,4.))!!')');
           end;
        end;
        whrcls_per=symget('whrcls_per');
        put "WHRCLS_PER: " whrcls_per;
     run; 

     /* Test om der er valgt mere end ét orgid */
     %if %sysfunc(countw(&org_special_list)) GT 1 %then %let ids='';
     %else %let ids=&org_special_list;

     %let ids_overniv="&overnivkode";
     %let whrcls_RSD_special=and mapid eq "RSD";
  %end;


  /* Specielt for HR Personaleomsætning */
  %else %if %sysfunc(strip("&indkid_erstat")) EQ "4" %then
  %do;
    %if "&addClass" eq "periode" %then %do;
      %let whrcls_per=&whrcls_per;
      /*%let ids="&org";*/
     %let ids=&org_special_list;
     %let ids_overniv="&overnivkode";
     %let whrcls_RSD_special=and mapid eq "RSD";
      %put NOTE: Programmet vedr. graf køres;
    %end;
    %else %do;
     %let whrcls_per=(periode_fra_primo eq "&minper" and periode_til_ultimo eq "&maxper" );

     /*%let ids="&org";*/

    %let ids=&org_special_list;

    %let ids_overniv="&overnivkode";
    %let whrcls_RSD_special=and mapid eq "RSD";
     %put NOTE: Der udarbejdes en speciel formel for indikator=4 --> indkid=&indkid;
    %end;
  %end;

  %else %do;

     %let whrcls_per=&whrcls_per_orginal;
     %let ids=&ids_orginal;
	 %let aar=&aar_original;
     %let ids_overniv=&ids_overniv_orginal;
     %let whrcls_RSD_special=and 1=1;

  %end;

  /* Specielt for HR personaleforbrug */
  %global addSum_kol
          addStat_kol
  ;
  %if %sysfunc(strip("&indkid_erstat")) EQ "7" %then
  %do;
     * Hent månedsdivisorere fra styretabel;
     data maanedsdivisor;
         set HRbiLOst.LOEN_STT_maanedsdivisor;
     run;

*Dette gøres for at få den korrekte nævner
eksempelvis HR_jura 2011 (oprettet sep), tidligere ville nævneren(divisor)
så blive taget ud fra de 4 måneder der var data for, men det vil 
ikke være korrekt, da divisor skal tages for hele den valgte periode uanset
om der er personer ansat eller ej(divisor=nomerings arbejdstimer opdelt pr år og mdr;

	 proc sql noprint;
	   	create table maanedsdivisor_for_perioden as
	   	select * 
	   	from HRbiLOst.LOEN_STT_maanedsdivisor
	   	where periode between "&aar&mdfra" and "&aar&mdtil"
	 ;
	 quit;
	



     %macro tilfoejDivisor(tabel);
	 %global divisor_for_perioden;
        proc sql;
           create table &tabel as
           select a.*, b.divisor
           from &tabel a left join maanedsdivisor b
           on a.periode EQ b.periode
           ;
		   /* Tilføj divisorværdi for måneden året før */
           create table &tabel as
           select a.*, b.divisor as divisor_sidste_aar
           from &tabel a left join maanedsdivisor b
           on put( intnx( 'MONTH', input( a.periode, yymmn6. ), -12 ), yymmn6. ) EQ b.periode
           ;
           select sum(divisor) into: divisor_for_perioden 
           from maanedsdivisor_for_perioden
           ;
        quit;


     %mend;
	%let divisor=divisor_for_perioden;
     %let addSum_kol=divisor divisor_sidste_aar;
     %let addStat_kol=sum(divisor)=divisor sum(divisor_sidste_aar)=divisor_sidste_aar;
  %end;
  %else %do;
     %let addSum_kol=;
     %let addStat_kol=;
  %end;


  %mend _speciel_whrcls;
  %_speciel_whrcls;
  
     /* Specielt for Måltal for sygefravær */
  %if %sysfunc(strip("&indkid_erstat")) EQ "17" %then
  %do;
     %let aar=%substr(&minper,1,4);
     %let whrcls_per=( periode = "&aar" );

     /* Test om der er valgt mere end ét orgid */
     %if %sysfunc(countw(&org_special_list)) GT 1 %then %let ids='';
     %else %do;
      %let ids=&org_special_list;
	  %let ids_overniv=&org_special_list;

	%let whrcls_RSD_special=and mapid in(&ids);
	 %end;
  %end;
   /* Specielt for fraværsprognose*/
  %if %sysfunc(strip("&indkid_erstat")) EQ ("20") or %sysfunc(strip("&indkid_erstat")) EQ ("22") %then %do;

	*OBS;%*let ids="RSD";
	%let whrcls_per=(periode="&minper.");
	     %*let aar=%substr(&minper,1,4);
     %*let whrcls_per=( substr(periode,1,4) = "&aar" );

	%if %sysfunc(countw(&org_special_list)) GT 1 %then %let ids='';
     %else %do;
      %let ids=&org_special_list;
	  %let ids_overniv=&org_special_list;

        %let whrcls_RSD_special=and mapid in(&ids);
	 %end;
  %end;

  /*danner tabeller for Regionalt niveau*/
    %put Note: Kommuneindikator summering på periode og analyservariable: &sum_kol;
 
    proc means data=&ds(where=(&whrcls_per and indikator_id="&indkid_erstat" &whrbench &whrcls_RSD_special)) nway missing noprint;
    class indikator_id periode;
    var &sum_kol;
    output out=kommune_indikator_sum(drop=_type_ _freq_) &stat_kol;
    run;




    /* Specielt for HR personaleforbrug */
    %if %sysfunc(strip("&indkid_erstat")) EQ "7" %then
    %do;
       %tilfoejDivisor(kommune_indikator_sum);

	   
    %end;


   %*put Note: Kommuneindikator summering på analyservariable: &sum_kol;
    proc means data=kommune_indikator_sum nway missing noprint;
    class indikator_id &addClass;
    var &sum_kol &addSum_kol;
    output out=kommune_indikator_sum(drop=_type_) &stat_kol &addStat_kol;
    run;  

		


%*put Note: Lokalindikator summering på periode og analyservariable: &sum_kol;

    %let fordelclass= %sysfunc(tranwrd(&fordelclass,lisid,mapid));



/*danner tabeller for specifikt udvalgt mapid-niveau*/
   %*put NOTE: ds=&ds;

%if &indkid_erstat = 1 |  &indkid_erstat = 2 | &indkid_erstat = 3 | &indkid_erstat = 23 | &indkid_erstat = 50 | &indkid_erstat = 18 | &indkid_erstat = 19 | &indkid_erstat = 7 | &indkid_erstat = 8 | &indkid_erstat = 60 | &indkid_erstat = 61  %then %do;

    proc sql noprint;
    create table orgc as
    select *
    from &ds
    where mapid in
    (
	select distinct child
        from hrbilost.hr_mapid
        where &whterm
    )
    ;
    quit;

    proc means data=orgc(where=(&whrcls_per and indikator_id="&indkid_erstat")) nway missing noprint;
    class indikator_id periode &fordelClass;
    var &sum_kol;
    output out=lokal_indikator_sum &stat_kol;
    run;

%end;
%else %do; 
%put NOTE: brian her ids=&ids;



    proc means data=&ds(where=(&whrcls_per and indikator_id="&indkid_erstat" and mapid in(&ids))) nway missing noprint;
    class indikator_id periode &fordelClass;
    var &sum_kol;
    output out=lokal_indikator_sum &stat_kol;
    run;

		


%end;


    /* Specielt for HR personaleforbrug */
    %if %sysfunc(strip("&indkid_erstat")) EQ "7" %then
    %do;
       %tilfoejDivisor(lokal_indikator_sum);
    %end;





    %*put Note: Lokalindikator summering på analyservariable: &sum_kol; 
    /*SDKTHJ Her er der et problem med logikken i forbindelse med grafikken for personaleomsætning - Tilføjet periode som classs 210513*/
    %put SDKTHJ addclass=&addClass fordelclass=&fordelClass;
   proc means data=lokal_indikator_sum nway missing noprint;
    class indikator_id &addClass &fordelClass ;
    var &sum_kol &addSum_kol;
    output out=lokal_indikator_sum(drop=_type_) &stat_kol &addStat_kol;
    run;
	


/*danner tabeller for overniveau*/                                   /*skal have lavet en ny macro som indeholder id'erne for det aktuelle overniveau*/

%if &indkid_erstat = 1 |  &indkid_erstat = 2 | &indkid_erstat = 3 | &indkid_erstat = 23 |&indkid_erstat = 50 | &indkid_erstat = 18 | &indkid_erstat = 19 | &indkid_erstat = 7 | &indkid_erstat = 8 | &indkid_erstat = 60 | &indkid_erstat = 61 %then %do;

    proc sql noprint;
    create table orgp as
    select *
    from &ds
    where mapid in
    (
	select distinct child
        from hrbilost.hr_mapid
        where &whtermov
    )
    ;
    quit;


   proc means data=orgp(where=(&whrcls_per and indikator_id="&indkid_erstat")) nway missing noprint;
    class indikator_id periode &fordelClass;
    var &sum_kol;
    output out=overniv_indikator_sum &stat_kol;
    run;

%end;
%else %do;

   proc means data=&ds(where=(&whrcls_per and indikator_id="&indkid_erstat" and mapid in(&ids_overniv))) nway missing noprint;
    class indikator_id periode &fordelClass;
    var &sum_kol;
    output out=overniv_indikator_sum &stat_kol;
    run;

%end;




    /* Specielt for HR personaleforbrug */
    %if %sysfunc(strip("&indkid_erstat")) EQ "7" %then
    %do;
       %tilfoejDivisor(overniv_indikator_sum);
    %end;


    %*put Note: overniv indikator summering på analyservariable: &sum_kol; 
   proc means data=overniv_indikator_sum nway missing noprint;
    class indikator_id &addClass &fordelClass ;
    var &sum_kol &addSum_kol;
    output out=overniv_indikator_sum(drop=_type_) &stat_kol &addStat_kol;
    run;


   %if "&nuniq" ne "" %then %do;
        %put Note: Der skal optælles unikke værdier med følgende: &nuniq; 
        proc sql;
        create table nuniq_kom as
        select &nuniq, indikator_id
        from &ds
        where &whrcls_per
      and indikator_id="&indkid_erstat"
      &nuniq_whr
        group by indikator_id;
        quit;

        proc sql noprint;
        create table orgc as
        select *
        from &ds
        where mapid in
        ( 
	   select distinct child
           from hrbilost.hr_mapid
           where &whterm
        )
        ;
        quit;

      proc sql;
        create table nuniq_lok as
        select &nuniq, indikator_id
        from orgc
        where &whrcls_per
        and indikator_id="&indkid_erstat"
      &nuniq_whr
        group by indikator_id;
        quit;

/*
      proc sql;
        create table nuniq_lok as
        select &nuniq, indikator_id
        from &ds
        where &whrcls_per
        and mapid in(&ids)
        and indikator_id="&indkid_erstat"
      &nuniq_whr
        group by indikator_id;
        quit;
*/

      data kommune_indikator_sum;
      merge kommune_indikator_sum nuniq_kom;
      by indikator_id;
      run;



      data lokal_indikator_sum;
      merge lokal_indikator_sum nuniq_lok;
      by indikator_id;
      run; 


 
      
   %end;
  




  %*put Note: Beregner indikator: &indktext, formel: %str(&indkformel);
  %let omr=;
  %let omr=lok;


/*proc format;
	value smiley
		1 = "<img src='http://srvesbwebsas10.rsyd.net/sasrapporter/images/bar_chart.gif' />"
		2 = "<img src='http://srvesbwebsas10.rsyd.net/sasrapporter/images/bar_chart.gif' />"
		3 = "<img src='http://srvesbwebsas10.rsyd.net/sasrapporter/images/bar_chart.gif' />";
run;*/


  *Gøres da der skal beregnes pr. år også selvom der i rapporten er valg på tværs af år (aftalt med Lise Rasmussen fra HR);

  %if %upcase(&stp_graf_rapport) = JA %then %do; /* Betyder at det anvendes fra graffunktionaliteten*/
  %put SDKTHJ: Dette step eller det foregående skal ændres da personaleomsætningsgraf giver en fejl. Årsagen er at periode ikke er med i lokal_indikator_sum på dette tidspunkt.;
    
    %macro Check_var_exist(ds,var);
        %local existrc;
		%let existrc=0;
        %if %sysfunc(exist(&ds)) %then %do;
            %let dsid=%sysfunc(open(&ds));
            %if &dsid %then %do;
               %let existrc=%sysfunc(varnum(&dsid,&var));	     
               %let dsid=%sysfunc(close(&dsid));
            %end;            
        %end;
        &existrc.
    %mend;

    %if %check_var_exist(lokal_indikator_sum,periode) ne 0 %then %do;
       proc sql noprint;
   	  create table lokal_indikator_sum as
   	  select *, substr(strip(periode),1,4) as aar
   	  from lokal_indikator_sum
   	;
       quit;
    %end;
    %else %do;
       proc sql noprint;
	  create table lokal_indikator_sum as
	  select *, '' as aar
	  from lokal_indikator_sum
	;
       quit;
    %end;

    %if %check_var_exist(KOMMUNE_INDIKATOR_SUM,periode) ne 0 %then %do;
       proc sql noprint;
	  create table KOMMUNE_INDIKATOR_SUM as
	  select *, substr(strip(periode),1,4) as aar
	  from KOMMUNE_INDIKATOR_SUM
	;
       quit;
    %end;
    %else %do;
       proc sql noprint;
	  create table KOMMUNE_INDIKATOR_SUM as
	  select *, '' as aar
	  from KOMMUNE_INDIKATOR_SUM
	;
       quit;
    %end;

    %if %check_var_exist(overniv_indikator_sum,periode) ne 0 %then %do;
       proc sql noprint;
	  create table overniv_indikator_sum as
	  select *, substr(strip(periode),1,4) as aar
	  from overniv_indikator_sum
	;
	quit;
    %end;
    %else %do;
       proc sql noprint;
	  create table overniv_indikator_sum as
	  select *, '' as aar
	  from overniv_indikator_sum
	;
	quit;
    %end;

*gøres da grafen for de år hvor der ikke er data vil blive løst til 1 (grundet retain statement og if first.aar;
	data lokal_indikator_sum;
     set lokal_indikator_sum;
      array missing(*) _numeric_;
	   do i=1 to dim(missing);
	    if missing(i)=. then missing(i)=0;
	   end;
 	run;
  %end;
  %else %do;
 /* Nedenstående tabeller vil anvendes af nøgletal(her kan ikke vælges på tværs af år så år bliver unik, men efterfølgende kode gør brug
    af en by aar, hvorfor kolonnen skal eksistere*/
    proc sql noprint;
	  create table lokal_indikator_sum as
	  select *, '' as aar
	  from lokal_indikator_sum
	;
	  create table KOMMUNE_INDIKATOR_SUM as
	  select *, '' as aar
	  from KOMMUNE_INDIKATOR_SUM
	;
	  create table overniv_indikator_sum as
	  select *, '' as aar
	  from overniv_indikator_sum
	;
	quit;
  %end;

%put NOTE: ******************************;
%put NOTE: beregn_lok=&beregn_lok;
%put NOTE: speciel_formel=&speciel_formel;
%put NOTE: speciel_formel2=&speciel_formel2;
%put NOTE: ******************************;




  data beregn_lokal (drop=omr);
   &length_korr;
    set lokal_indikator_sum;
    length ROYE_type $1. indikator_besk $200. indikator_besk_link $100. num_target_value 8. indikator_gis_map 3. resultat  $150.;
   ROYE_type="&indkROYE";
    Indikator_besk="&indktext";
    sortering=&sort;
   Indikator_besk_link="&indkbesk";
   indikator_gis_map=&gismap;
   num_target_value=&num_target_value;
   indikator_id="&indkid";
    &beregn_lok;
   &speciel_formel;

   if indikator_id EQ '22' then resultat=put(farve_resultat1,smiley.);
   
   * Nøgletal med indikator_id 23 (corona sygefravær): fjernet resultater, hvis efter februar 2022.;
   if indikator_id EQ '23' and "&maxper" GT "202202" then resultat='';
   
  run;

*Hvis der skal beregnes år-til-data i graf udføres nedenstående step da beregningen af de 
 akk. data eller bliver forkerte , da akk. tal allerede er beregnet én gang (disse kan man 
 dog ikke anvende her da de skal "resættes" ved nytår;
%if &indkid=1 | &indkid=2 | &indkid=3 | &indkid=23 and %upcase(&stp_graf_rapport) = JA %then %do;
  data beregn_lokal;
    set beregn_lokal ;
	/*Denne formel indeholder blandt andet således at der for grafer
	bliver beregnet et gennemsnit pr. år, selvom der vælges på tværs af år*/
   &speciel_formel2;
%end;

  %if %sysfunc(strip("&indkid_erstat")) EQ "7" %then
    %do;



   %end;
 

  %let omr=kom;
  data beregn_kommune ;
   &length_korr ;
    set kommune_indikator_sum /*(drop=ansat_oprundet)*/;
    length ROYE_type $1. indikator_besk $200. indikator_besk_link $100. k_resultat$100. indikator_gis_map 3. ;
   ROYE_type="&indkROYE";
    Indikator_besk="&indktext";
    sortering=&sort;
   indikator_id="&indkid";
   Indikator_besk_link="&indkbesk";
   indikator_gis_map=&gismap;
   &beregn_kom;
   &speciel_formel;

   if indikator_id IN ('1' '2' '3' '23') then do;
    drop ansat_oprundet;
   end;
   if indikator_id EQ '17' then do;
     k_resultat=strip(put(sygefrav_region,percentN15.1));
     num_niv_resultat=sygefrav_region;
   end;
   if indikator_id EQ '20' then do;
     k_resultat=strip(put(prog_aarsniv_rsyd,percentN15.1));
     num_niv_resultat=prog_aarsniv_rsyd;
   end;
     if indikator_id EQ '22' then do;

	 k_resultat=put(farve_rsyd1,smiley.);
     *num_niv_resultat=farve_rsyd1;
   end;
   
   * Nøgletal med indikator_id 23 (corona sygefravær): fjernet resultater, hvis efter februar 2022.;
   if indikator_id EQ '23' and "&maxper" GT "202202" then k_resultat='';
   
  run; 

*Hvis der skal beregnes år-til-data i graf udføres nedenstående step da beregningen af de 
 akk. data eller bliver forkerte , da akk. tal allerede er beregnet én gang (disse kan man 
 dog ikke anvende her da de skal "resættes" ved nytår;
%if &indkid=1 | &indkid=2 | &indkid=3 | &indkid_erstat = 50 | &indkid=23 and %upcase(&stp_graf_rapport) = JA %then %do;
  data beregn_lokal;
    set beregn_lokal ;
	/*Denne formel indeholder blandt andet således at der for grafer
	bliver beregnet et gennemsnit pr. år, selvom der vælges på tværs af år*/
   &speciel_formel2;
%end;

 ;

  %let omr=niv;
  data beregn_overniveau (rename=(k_Resultat=niv_Resultat num_k_Resultat=num_niv_Resultat));
   &length_korr ;
    set overniv_indikator_sum /*(drop=ansat_oprundet)*/;
    length ROYE_type $1. indikator_besk $200. indikator_besk_link $100. indikator_gis_map 3. k_resultat $100.;
   ROYE_type="&indkROYE";
    Indikator_besk="&indktext";
    sortering=&sort;
   indikator_id="&indkid";
   Indikator_besk_link="&indkbesk";
   indikator_gis_map=&gismap;
   &beregn_kom;
   &speciel_formel;

   if indikator_id IN  ('1' '2' '3' '23') then do;
    drop ansat_oprundet;
   end;
   if indikator_id EQ '17' then do;
     k_resultat=strip(put(sygefrav_overniv,percentN15.1));
     num_niv_resultat=sygefrav_overniv;
   end;
   if indikator_id EQ '20' then do;
     k_resultat=strip(put(prog_aarsniv_overniv,percentN15.1));
     num_niv_resultat=prog_aarsniv_overniv;
   end;
 if indikator_id EQ '22' then do;
     k_resultat=put(farve_overniv1,smiley.);
     *num_niv_resultat=farve_overniv1;
   end;
   
   * Nøgletal med indikator_id 23 (corona sygefravær): fjernet resultater, hvis efter februar 2022.;
   if indikator_id EQ '23' and "&maxper" GT "202202" then k_resultat='';
   
  run; 

*Hvis der skal beregnes år-til-data i graf udføres nedenstående step da beregningen af de 
 akk. data eller bliver forkerte , da akk. tal allerede er beregnet én gang (disse kan man 
 dog ikke anvende her da de skal "resættes" ved nytår;
%if &indkid=1 | &indkid=2 | &indkid=3 | &indkid=23 and %upcase(&stp_graf_rapport) = JA %then %do;
  data beregn_overniveau;
    set beregn_overniveau ;
	/*Denne formel indeholder blandt andet således at der for grafer
	bliver beregnet et gennemsnit pr. år, selvom der vælges på tværs af år*/
   &speciel_formel2;
%end;
/*lokal: er for den valgte organisatoriske enhed
  overniveau: er for den overordnede organisation
  kommune er for hele regionen*/

    proc append base=total_lokal data=beregn_lokal /*(drop=&sum_kol)*/ force;
    run;



    proc append base=total_kommune data=beregn_kommune/*(drop=&sum_kol)*/ force;
    run;

	proc append base=total_overniveau data=beregn_overniveau force;
    run;


  %end;

%mend beregn_indikator;



/* Denne macro læser metadata omkring nøgletallene til brug for udtræk, summering og beregninger  */
%macro laes_indikator;
  %global ds indkid indktext indkkol indkbeskId indkformel indkROYE sort indkBesk indkid_erstat ;

  %let dsid=%sysfunc(open(indikator));
  %if &dsid=0 %then %put Indikator_dim_view kunne ikke åbnes;
  %else %do;
     %let antobs=%sysfunc(attrn(&dsid,NLOBS));
    %put note: Der blev fundet &antobs nøgletal til overblikket;
     %let rc=%sysfunc(fetch(&dsid));
     %do %while(&rc=0);
         %let ds        =%sysfunc(getvarc(&dsid,%sysfunc(varnum(&dsid,Indikator_data))));
       %let indkid    =%sysfunc(getvarc(&dsid,%sysfunc(varnum(&dsid,Indikator_ID))));
      %let indkid_erstat    =%sysfunc(getvarc(&dsid,%sysfunc(varnum(&dsid,Indikator_ID_erstat))));
       %let indktext  =%sysfunc(getvarc(&dsid,%sysfunc(varnum(&dsid,Indikator_besk))));
       %let indkbeskId=%sysfunc(getvarc(&dsid,%sysfunc(varnum(&dsid,Forklaring_ID))));
       %let indkROYE  =%sysfunc(getvarc(&dsid,%sysfunc(varnum(&dsid,ROYE_type))));
       %let sort      =%sysfunc(getvarn(&dsid,%sysfunc(varnum(&dsid,sortering))));
       %let indkBesk  =%sysfunc(getvarc(&dsid,%sysfunc(varnum(&dsid,Indikator_besk_link))));
       %let indkBESK  = THJ TEST;




       %let gismap    =%sysfunc(getvarn(&dsid,%sysfunc(varnum(&dsid,Indikator_gis_map))));
       %put Indikator variable: &ds, &indkid,&indkid_erstat, &indktext, &indkbeskId, &indkROYE, &sort, &indkBesk, &gismap;        
       %beregn_indikator;  
       %let rc=%sysfunc(fetch(&dsid));
     %end; 
  %end;
  %let rc=%sysfunc(close(&dsid)); 

 
%mend laes_indikator;
%laes_indikator;






proc sort data=total_lokal; by indikator_id &addClass;
proc sort data=total_kommune; by indikator_id &addClass;
proc sort data=total_overniveau; by indikator_id &addClass;




/***************************/
/*********måltal************/

 
%macro koeres_fra_graf;
  %if %upcase(&stp_graf_rapport) = JA %then %let stp_graf=;
    %else %let stp_graf=and %str(&)side;
%mend koeres_fra_graf;
%koeres_fra_graf



data reptab;
merge total_lokal total_kommune total_overniveau;
by indikator_id &addClass;
run;



%macro yeartodate;

%if &indkid=1 | &indkid=2 | &indkid=3  %then %do;

	data ff;
	set total_lokal;
	aar=substr(periode,1,4);
	mdchk=input(substr(periode,5,2),8.);
	run;

	/* Her skal vi fjerne de måneder der ikke skal medtages i tidligere år - eksvis jan-mar */

	proc sql noprint;
	select max(periode), input(substr(max(periode),5,2),8.) into :maximper , :chkmt
	from total_lokal
	where num_resultat ne .
	;
	delete from ff
	where mdchk > &chkmt
	;
	quit;

	%if &chkmt=1 %then %let mt=Jan;
	%if &chkmt=2 %then %let mt=Fan;
	%if &chkmt=3 %then %let mt=Mar;
	%if &chkmt=4 %then %let mt=Apr;
	%if &chkmt=5 %then %let mt=Maj;
	%if &chkmt=6 %then %let mt=Jun;
	%if &chkmt=7 %then %let mt=Jul;
	%if &chkmt=8 %then %let mt=Aug;
	%if &chkmt=9 %then %let mt=Sep;
	%if &chkmt=10 %then %let mt=Okt;
	%if &chkmt=11 %then %let mt=Nov;
	%if &chkmt=12 %then %let mt=Dec;

	%if &indkid=1 %then %do;

	proc sql;
	create table danres as
	select distinct aar, sum(timer_sygefravaer) as b1, sum(enhed) as e1,sum(timer_sygefravaer_sidste_aar) as b2, sum(enhed_sidste_aar) as e2
	from ff
	group by aar
	;
	quit; 

	%end;

	%if &indkid=2 %then %do;

	proc sql;
	create table danres as
	select distinct aar, sum(timerk_sygefravaer) as b1, sum(enhed) as e1,sum(timerk_sygefravaer_sidste_aar) as b2, sum(enhed_sidste_aar) as e2
	from ff
	group by aar
	;
	quit; 

	%end;

	%if &indkid=3 %then %do;

	proc sql;
	create table danres as
	select distinct aar, sum(timerl_sygefravaer) as b1, sum(enhed) as e1,sum(timerl_sygefravaer_sidste_aar) as b2, sum(enhed_sidste_aar) as e2
	from ff
	group by aar
	;
	quit; 

	%end;

	%if &indkid=23 %then %do;

	proc sql;
	create table danres as
	select distinct aar, sum(timer_sygefravaer) as b1, sum(enhed) as e1,sum(timer_sygefravaer_sidste_aar) as b2, sum(enhed_sidste_aar) as e2
	from ff
	group by aar
	;
	quit; 

	%end;

	proc sql;
	select max(periode) into :maximper
	from total_lokal
	where num_resultat ne .
	;
	quit;

	data t1 (keep = aar verdi txt);
	length txt $50.;
	set danres;
	verdi=b1/e1;
	txt=aar||" Jan- &mt.";
	run;

	data t2 (keep = aar verdi txt);
	length txt $50.;
	set danres;
	verdi=b2/e2;
	txt=aar-1||" Jan- &mt.";
	run;

	/*
	proc sql;
	create table t3 as
	select indikator_3
	from hrlobstt.HR_LOB_STT_forside_data
	where mapid="&org."
	;
	quit;

	data t3 (keep=aar verdi txt);
	set t3;
	aar=put(year(date()),$4.);
	verdi=input(compress(indikator_3,'%'),8.)/100;
	txt="Forventet fravær";
	run;

	proc sql;
	create table t4 as
	select periode as aar, sygefrav_mapid as verdi, 'Måltal' as txt
	from HRbiLOst.HR_LOB_STT_maaltal_sygefrav
	where mapid="&org." and periode in
	(
		select distinct aar
		from danres
	)
	;
	quit;
	*/

	data nyhent;
	length aar $4. verdi 8. txt $50.;
	set t1 t2;
	run;
%end;

%mend yeartodate;

%macro chkmak;
	%if %symexist(yearflag) %then %do;
		%yeartodate;
	%end;
%mend chkmak;
%chkmak;


%macro anonymiser();



 %if %symexist(WIDGETID) /*or "&stp_graf_rapport" eq "ja"*/ %then %do;
   %* Find evt. oplysninger om kolonner der skal anonymiseres fra dataset ;
   data _null_;
     set HRbiLOst.HR_LOB_STT_detail_anonym end=last;
     *where indikator_ID = "&indkid";
    where indikator_ID IN (%hentGenerelVaerdi(HR,indk_drop_ansat_oprundet));
     call symput('antal_kol',antal_kol);
     call symput('nulstil_kols',nulstil_kols);
     call symput('anonym_kols',anonym_kols);
     /*min * op med en faktor som tager højde for at ansat_oprundet akkumuleres for hver måned,
     hvilket betyder at min værdien skal øges sammen med*/
     call symput('min',strip((put(min,8.))* (abs(&maxper - &minper)+1)-(abs(&maxper - &minper))));
    

   run;
   %* Kun hvis indikator_ID findes i HRbiLOst.HR_LOB_STT_detail_anonym gøres nedestående;
   %if %symexist(anonym_kols) %then %do;
     %* Gør upcase og indsæt blank før og efter med udgangspunkt i oprindelig gruppering;
     
       proc format;
         value anonym&min.v 
               . = "<&min"
      ;
       run;

       data reptab;
         set reptab;
      if indikator_id in (%hentGenerelVaerdi(HR,indk_drop_ansat_oprundet)) then do;
      if &antal_kol < &min then do;
          %do i=1 %to %sysfunc(countw(&nulstil_kols));
            %let kol = %scan(&nulstil_kols,&i);
          &kol = .;
          %end;
          %do i=1 %to %sysfunc(countw(&anonym_kols));
            %let a_kol = %scan(&anonym_kols,&i);
          &a_kol='-';
          %end;
         end;
       end;
        format &antal_kol anonym&min.v.;
       run;

   %end;
%end;
%mend anonymiser;
%anonymiser();



proc sort data=reptab;by roye_type sortering;
run;


*debugger;
