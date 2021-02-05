#!/usr/bin/env bash
# -*- wisp -*-
GUILE=guile
if ! ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -c '' 2>/dev/null; then
    ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) -c '(import (language wisp spec))' >/dev/null 2>&1
fi
PROG="$0"
if [[ "$1" == "-i" ]]; then
    shift
    exec -a "${PROG}" ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -x .w -e '(dryads-wake)' -- "${@}"
else
    exec -a "${PROG}" ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -x .w -e '(dryads-wake)' -c '' "${@}" 2>/dev/null || echo "${PROG} died" >2 && false
fi
; !#

;; for emacs (progn (defun test-this-file () (interactive) (save-current-buffer) (async-shell-command (concat (buffer-file-name (current-buffer)) " --test"))) (local-set-key (kbd "<f9>") 'test-this-file))

define-module : dryads-wake
    . #:export : main


import
    only (srfi srfi-19) current-date date->string string->date date->time-utc time-utc->date
                      . make-time time-utc time-duration add-duration current-time
    only (srfi srfi-9) define-record-type
    only (ice-9 pretty-print) pretty-print
    only (ice-9 format) format
    only (srfi srfi-1) first second third alist-cons assoc lset<= lset-intersection lset-difference remove
    only (ice-9 ftw) scandir
    only (ice-9 rdelim) read-line
    enter
    only (d6) roll check
    doctests

define version "0.0.0 just-do-it"

define game-state-initial
    ' : profiles (juli (player-character) (explain . 12) (fast-talk . 12) (fight . 6)) (dryad (explain . 9) (fast-talk . 9) (fight . 18))
      scene . first-encounter


define first-names
    map symbol->string '(Aatsista Abbas Abbott Abd Abdel Abdol Abdul
          AbdulrahmanAbhari Abdus Abel Abolfadl Abraham Abu Abū
          Abul Abulcasis Achim Ada Adalbert Adam Addison Adele
          Adilson Adnan Adolf Adolfo Adolph Adolphe Adrian Adrien
          Agostino Ahearn Ahmad Ahmed Aimé Air Akhtar Al Alain Alan
          Albert Alberte Alberto Albrecht Aldo Alec Alejandro
          Alexander Alexandre Alexei Alexis Alexius Alfred Alhazen
          AlhazenAmuli Ali Alicia Alistair Allan Allen Allenna
          Allvar Alois Alonzo Alphonse Alsayed Altman Alvar Alvin
          Alwin Amasa Ambrose Ambrozic Amin Amir Anatol Anders
          André Andreas Andrei Andrew Andy Angélique Anil Animesh
          Anita Ann Anna Anousheh AnsariAn Anselm Anthony Antoine
          Anton Antonella Antonio Antonius Ányos Aqa Arbour Arden
          Armand Armin Armstrong Arnaldo Arndt Arne Arnold Arnoult
          Arthur Arun Arvid AryabhataBaudhayana Asad Asaph Aseem
          Ashok Ashoke Asper AstarabadiAufi Astronomers Athanase
          Athanasius Atul Auer August Auguste Augustin Augusto
          Augustus Aurel AverroesAl AverroesAvicenna AverroesIbn
          AverroesIbn AverroesIbn Avi AvicennaAbd AvicennaAbū
          AvicennaAl AvicennaAzophi AvicennaHakim AvicennaIbn Axel
          Axworthy Aziga Aziz Azizul Azod Ba Bacharuddin
          BaghawiBahai Bagshaw Bain Baldwin Balfour BalkhiBalkhi
          BalkhiBanū Baltovich Baltzar Bandura Bangxing Banū
          Barbara Barlaam Barlow BarmakBayhaqi Barrie Barringer
          Barry Bartholomew Bartolomeo Baruj Bascom Beatrice Beatty
          Becky Bee Bégin BehbahaniIbn Beker Béla Belaney Bell
          Belsazar Ben Benedict Bengt Benjamin Benoît Berend Berger
          Bernard Bernardo Bernd Bernhard Bernt Berta Berthold
          Besette Beth Bethune Bhāskara Biéler Big Bigelow Bill
          Billy bin Bindy Bing Birbal Birjandi BiruniBukhari Bishop
          Bjarni Björn Black Blass Blaylock Blondin Blusson Bob
          Bombardier Bonnie Boris Bourassa Bourgault Boyd Boyle
          Braden Bradley BrahmadevaBrahmagupta Brant Brendan
          Brethren Brian Bridget Brigadier Broadbent Brockhouse
          Bronfman Brook Brossard Brother Brown Bruce Bruno Brunt
          Bryan Buck Bucke Bùi Bukhtishu BukhtishuBukhtishu Bull
          Burzoe Bửu Cai Caleb Callaghan Callinicus Calvert Calvin
          Camille Campbell Campeau Captain Carbonneau Cardinal
          Carey Carl Carlo Carlos Carol Carolus Carroll Caryl
          Caspar Cassius Caten Cato Cecil Celeste Cerny César
          Cesare Chambers ChanakyaCharaka Chang Chante Chao Charles
          Charlotte Chauncey Chemistry Chen Chester Chiara Chief
          Chien Childs Chris Chrisholm Christian Christiane
          Christof Christoph Christophe Christopher Chu Clague
          Claire Clarence Clark Claude Claudia Claus Clifford
          Coching Cohen Cojocaru Colin Colonel Conrad Constantine
          Constantinos Cooke Copps Corentin Corrado Cossette Craig
          Cummings Cumrun Cumshewa Cunning Currie Cynthia Damian
          Dan Daniel Dankmar Danny Dave David Davidson Dean Death
          Debora Deborah Deepak DeGroote Delfino Demetrius Dennis
          Derek Derry Desmarais Detlev DeWitt Diamond Dian Dick
          Didymos Diederich Diederik Diedrich Dieter Dinawaree
          DīnawarīDinawaree Ding Dionysios Dionysius Dmitri Dmytruk
          Dobbin Don Donald Donaldson Doris Doug Dougal Douglas Dow
          Dr Dragoljub Dreimanis Dries Dwight Eastman Eaton Ebbers
          Ebenezer Eberhard Ed Edgar Edmond Edmund Edouard Édouard
          Edsger Eduard Edward Edwin Efstratios Eilhard Eleftherios
          Eleuthère Eli Eliakim Elias Élie Elijah Elisabeth
          Elizabeth Ellen Elliot Elmer Eloise Elsa Elsayed Elsie
          Elwin Eman Emanuel Emil Emile Émile Émilie Emily
          Engelbert Enne Enrico Enzo Ephraim Eric Erich Erik Erna
          Ernest Ernesto Ernst ErnstViktor Erwin Esfarayeni Essam
          Etienne Étienne Eugen Eugene Eugène Eugenio Eustachio
          Eustathius EutociusChronas Eva Evangelista Evans Évariste
          Evliya Fabian Fabrice Faheem Fairclough Farabi Farghani
          Fariborz Farid Farkas Farouk Farsi Faten Fausto Fawzia
          Fazari Fazle Fazlur Federico Felice Felix Félix Fenerty
          Ferdinand Ferdinando Ferdowsi Ferid Fernando Fessenden
          Feyz Fields Filippo Fisher Florian Flossie Fonyo Fooke
          Foote Forrest Fortunio Fox Frances Francesco Francis
          Franciscus François Françoise Frank Franklin Franks Frans
          Franz Fraser Fred Frédéric Frederick Frieder Friederich
          Friedrich Fritjof Fritz Frum Frye Fuller Fullerian
          Gabriel Gabrielse Gabrio Gaetano Gajendra Galbraith
          Galileo Gamal Ganapathi Gao Gardezi Gaspard Gaspare
          Gaston Geber Gene General Georg George Georges Georgi
          Georgios Gerald Gerard Gerd Gerhard Gerhart Germinal
          Gernot Gerry Gertrud Gesner GhazaliGilani Ghiyāth
          Giacinto Giacopo Giambattista Gian Gianni Gianpiero
          Giauque Gilbert Gill Gilles Giorgio Giovanni Giuliano
          Giulio Giuseppe Gopalasamudram Gordon Goresky Gorgani
          Gosling Gösta Gottfried Gotthilf Gotthold Gottlob Grace
          Grady Graeme Granholm Grant Greg Gregor Gregorio Gregory
          Grete Grigori Grote Groulx Guenter Guglielmo Guido Guité
          Günter Günther Guo Guoray Gustaf Gustav Gustavus Guujaaw
          Guy Gyula Håkan Hakim Hal HalayudhaJayadeva Hall Hallaj
          Haly Hamadani Hamed Hammad HanbalHarawi Haney Hannes
          Hanns Hans Hansen Har Harald Harawi Harish Harley Harlow
          Harold Haroon Haroutioun Harren Harriet Harriette
          Harrison Harry Hartmut Harvey Hasan Hasani Haskell Hassan
          Hawley Hawthorne He Heber Hechtman Hector Hedy Heide
          Heike Heiko Heinrich Heinz Helen Helga Helge Helmut
          Helmuth Hendrik Henning Henri Henriette Henry Herbert
          Herman Hermann Herrick Hervé Herzberg Hessaby Hezarfen
          Hibat Hierocles Hieronymus Hillier Hippolyte Hiram
          hitects Hjalmar Ho Homayoun Homi Homolka Hongjia Hoodless
          Horace Horst Hotz Howard Howe Hsien Hubel Hubert Hugh
          Hugo Hulusi Humphrey Humphry Hunayn Ian Ibn Ibrahim
          Ignacio Ignatieff Ignaz Igo Ikhwan IlaqiIlyas Ingo Innis
          Ioannes Ion Ioulianos Ira Irene Irène Irit Irvine Irving
          Isaac Isfahani Ishaq Ishfaq Ishrat Isidore
          IstakhriIranshahri Ivan Jabbo Jābir Jack Jacks Jacob
          Jacques Jafar Jagadish Jagdish JaghminiJaldaki Jagmohan
          Jakob James Jamshīd Jan Jane Janet Janice Janne János
          Janus Jarrah Jay Jean Jeffrey Jegor Jennifer Jennings
          Jens Jeremy Jerome Jerry Jewgraf Jia Jiamo Jiang Jim Joan
          Joannes Joaquin Jochen Joe Joël Johan Johann Johannes
          Johanson John Johns Johnson Jon Jonas Jonathan Jones Jöns
          Jørgen José Josef Joseph Joshua Josiah Joyce József Jules
          Julia Julie Julien Julius June Jürgen Justin Justus
          JuvayniJuwayni JuzjaniJamasb Kailas Kajetan Kalidas Kamal
          Kamāl KarajiKashani Karel Karin Karl Karol
          KashfiKazerouni Kate Katharina Katherine Kathy Kazem Keen
          Kelvin Kenneth Kent Kerim KermaniKermani Kesterton Kevin
          Keyes KhademhosseiniKhazeni Khalid Khalil KhazeniKhayyám
          KhorasaniKhujandi KiamehrKhwarizmi Kieran Killam Kim
          Kimura Kirstin Klattasine Klaus Klein Knut Kometas Konrad
          Kotcherlakota Koyah Kristian Kristin Krogh KuhiKubra Kurd
          Kurt Kushyar Kyle Labib Labīd Lacombe Lagari Laliberté
          Lalji Lambton Lance Lanctôt Landon Landrum Langlois
          Laramie Larry Lars László Latimer Lauren Lawrence Layton
          Lazareanu Lazarus Lazzaro Le Lebrecht Lee Legere Leigh
          Leland Len Lennart Lenore Leo Leon Leonard Leonardo
          Leonhard Leonid Leontios Leopold Leopoldo Lépine Leslie
          Lester Lewis Li Lieselott Lieutenant Lillian Lisa Lise
          Liselotte Liu Loránd Lorenz Lorenzo Lorraine Lortie Lotfi
          Lothar Louis Lucien Lucius Luckett Ludolph Ludovic Ludvig
          Ludwig Luigi Luisa Luko Lutz Lybbert Lyman Lynn Ma
          Macalister Macdonald Macedonio Mackay Macoun Macphail
          MacPherson Mae Maged Magnus MahaniMohammad Mahbub Mahmoud
          Main Mainse Major MajusiMarvazi Malcolm Mance Mandrake
          Manfred Manindra Manne Mansbridge MansooriMuhammad
          Mansukh Mansur Manuel Maquinna Marc Marcel Marcela
          Marcellin Marcia Marcin Marco Marcus Marek Margaret
          Marguerite Marian Mariano Marie Marigny Marjorie Mark
          Markle Marks Marshall Marta Martin Martinus
          MarvaziMasawaiyh Mary Maryam MashallahMasihi Mathias Matt
          Matthew Matthias Matyáš Maurice Max Maxime Maximilian
          Maximus Mayer McCain McCoy McCulloch McGee McLachlin
          McLeod McLuhan McMillan McNeil McPherson McTavish Mead
          Meghnad Mehdi Mehmet Mehran Meinolf Melanie Melchisédech
          Menten Menyhért Merle Merrill Michael Michail Michel
          Michelangelo Middleton Mihajlo Mike Milgaard Mills Mir
          Mirko Mirza MiskawayhMostowfi Mo Mohamed Mohammad Molson
          Monica Monika Monte Monty Morgan Morgentaler Morin Moritz
          Morrow Moshe Mostafa Mountjoy Moustafa Moustapha Mozaffar
          Muhammad Muhammed Muḥyi Muise MullasadraMuqaffa Munir
          Munk Munro Murder Murray Mustafa MuwaffaqMuhammad Nachman
          Nader NagarjunaPingala NagawriNahavandi
          NahavandiNakhshabi Naismith Najab Naldrett Napoleone
          Narendra NasaviNatili Nasir Nasīr Nat Nathan Nathanael
          Nathaniel NaubakhtAl NaubakhtNaubakht NawbakhtyNawbakhti
          NayriziNaqshband Nazir Neil NeishaburiNeishaburi Nelson
          Neophytos Newman Nezami Nguyet Nicephorus Nicholas Nicola
          Nicolas Nicolaus Nicole Nicolò Niels Nikephoros Niketas
          Niklas Nikola Nikolai Nikolaos Nikolaus Nils Nima Nitya
          Niyaz Noam Noella Noga Norbert Noreen Norman Norwest Nur
          Nurbakhshi Ogden Olaus Olav Ole Olga Olinde Oliver Olson
          Omar Orest Ormsby Osborne Oscar Oskar Osler Othenio
          Othmar Ottaviano Otto Ottomar Ouyang Owen Padmanabhan
          Pafnuti Paikin Palmer Pan Pandurang Paolo Papineau
          ParacelsusClemens Parker Pasquale Patcha Patriarch
          Patrick Pattison Paul Pedro Pegahmagabow Pehr Pei Peltier
          Penfield Per Percy Perri Pervez Pete Peter Philip Philipp
          Philippe PiapotTecumseh Pickersgill Pickton Pierre Pieter
          Pietro Pinker Piri Pjotr Placidus Platon Polanyi Porritt
          Pouliot Prasanta Price Prince Prodromos Prof Prosper Qāḍī
          Qazi QazwiniQumi QumriQushayri Qutb Rachid Rafi Raghunath
          Raimondo Rainer Rajeev Rakesh Ralf Ralph Ralston Ram
          Ramesh Ranajit Randi Randy Ranj Raoul Ray Raymond
          RaziRazi Raziuddin Rear Rebecca Redpath Reeves Reichmann
          Reinhard Reinhold Rémy Ren Rene René Reyat Rhetorios Riaz
          RiazuddinAbdul Richard Rick Ricketts Riel Rivard Robert
          Roberta Roberto Roberts Robertson Rocha Roddam Rodney
          Roger Rogers Roland Rolf Rollo Ron Ronald Rosalind
          Rosalinde Rose Ross Roth Rousseau Roy Royal Rüdiger
          Rudolf Rudolph RumiRashid Rune Rupert Ruth Ruttan Ryan
          Ryerson Sabine Sabourin SabzevariSepahsalar Sackett Safer
          Saghani Saghir SahlSahl Saint Sake Salim Salimuzzaman
          Salman Salomon Salvatore Sam SamarqandiSamarqandi Sameera
          Samir Samuel Sandra Sandy Sanford Sangster Sanjeev Saputo
          SarakhsiSarakhsi SarakhsiSeifzadeh Saul Saunders Schawlow
          Schindler Schlumberger Schnarre Scholes Scipione Scott
          Sean Sebastian See Selim Selye Sergei Sergey Serhij
          Sethus Seymour Shahid Shahrastani ShahrazuriShahrazuri
          Shams Shanti Shao Shapur Sharaf Sharp Shawn Shaykh Sheikh
          Sheila Shen Shi Shinya ShiraziShirazi ShiraziSijzi
          Shoukai Shreeram Sicard Sidney Siegfried Siegmund Sigmund
          SijziSoleiman Silvanus Simard Siméon Simon Simpson Sir
          Siva SlumachSmith Smith Sofia Sofja Sol Song Sophie
          Sophus Sotirichos Srinivasa St. Stacy Stairs Stam Stanley
          Stanton Starkman Steele Stefan Stefano Stefanos Stelck
          Stephanie Stephanos Stephen Stephenson Steve Steven
          Stewart Strangway Stronach Stuart Studholme Su
          Subramanyan Suhrawardi Sujoy Sultan Sultana Sun Sunatori
          Sundback Sunder Sunil Susanne SushrutaVyasa Suzuki Svante
          Sven Sydney Syed Sylvestre Symeon Symons Sztybel
          TabaraniTabari TabariTabari TabriziTaftazani Taché Taha
          TahirTayfur Talgat Tamsin Tan Tanner Taqi TāriqTirmidhi
          Taryn Taube Taylor Tej Tekakwitha Terry Thatcher The Theo
          Theodigios Theodoghius Theodor Theodore Théodore
          Theodoros Theofilos Thériault This Thomas Thomson
          Thorvald Tiberius Till Tilley Tim Timotheos Timothy Tipu
          Tobias Todd Toffy Tom Tommaso Tong Tony Torsten Traugott
          Trinh Trueman Truscott Tuan TusiTusi Tyrrell Uchida Ugo
          Ulisse Ulrich Ulugh Urbain Uriel Urry Usamah Utpal Uwe
          Václav Vainu Valentin Vanier Vannoccio Vaughan
          Venkatraman Vernon Vickrey Vicky Victor Vidus Vijay
          Vikram Viktor Vilhelm Vincent Vincenzo VincenzoFederico
          Vinod Vinton Vito Vittorio Vladimir Volker Waddah Walker
          Wallace Waloddi Walter Walther Wang Waqidi Ward Warder
          Warner Warren Wasylyk Watson Wei Wendell Weng Weniamin
          Werbowy Werner Wernher Weston Wickanninish Wiktor Wilbur
          Wilfried Wilhelm Willem William Williams Willson Willy
          Wilma Wilson Win Winegard Wladimir Władysław Wo Woldemar
          Wolfgang Wolfram Woodbine Woodrow Woodward Wu Xavier
          Xiangzhong Xiaobo Xie Xuong Yang Yao Yaqūb YazdadYaqūb Ye
          Yehia Yehuda Yellapragada Yingjie York Yoshihiro Young Yu
          Yuanzhang Yumn Yusuf Zacharias Zachary Zaghloul zahid
          ZaiyatZamakhshari Zarrin Zayn Zhang Zhao Zheng Zhou Zhu
          Zhuang Zimmer Zygmunt)

define last-names
    map symbol->string '(Abarth Abbas Abbās
        Abbe Abdollah Abdul Abdulaziz Abel
        Abenragel Abhay Abhyankar abi Abi
        Abidi Abolfadl Abol-fath Abol-hasan Abouleish
        Abraham Abu Achache Achard
        Acropolites activists actors Adam Adams
        Adelaide Adelson-Welski Adhémar Adler Admiral
        Adolf Adolph Aepinus Aeronautical Afek
        Afzal Agnes Agnethler Agrawal Agre
        Ahad Ahmad Ahmed Ahmet Aho
        Ahuja Aimee Airy
        Aitken Akhtar al Ala
        Alabbas Alan Alana Baghdaadi Baghdadi
        Baitar Balkhi Banna Battānī
        Albers Albert Bīrūnī Alboacen Būzjānī
        Alcock Darir Alderson Din Dīn
        Aldini Dowleh Aleksis Alexander Alexandre
        Alexandrinos Alexandrowitsch Alexejewitsch Fārisī Fazari
        Alfred Alfvén Gazzar Habib Hamīd
        Harrānī Hasan Haytham Ali Alī
        Idrisi Istikmal Alivisatos Jawharī Jazzar
        Jurajani Kāshī Khatib Khāzin Khujandi
        Khwārizmī Allah Allan Latif Allee
        Allègre Allen Allenby Allman Maghribī
        Majusi Muqaddasi Mutaminwas Muwaffak
        Nafis Alon Alonzo Aloysius Alpert
        Alphonse Qalasādī Qalqashandi Qasim Quff
        Qūhī Rahman Rahman Rahwi Alroy
        Rūmī Sadiq Safa Samarqandī Shatir
        Alshaykh Shirazi Alt
        Tabari Alter Thahabi Althaus Altmeyer
        Turabi Tusi Tūsī Uqlidisi
        Alwall Yaman Zahrawi Zarqālī Alzinger
        Amaldi Amandus Amara Ambroise Ambronn
        Ambrose Ambrosius Amdahl Amed Amedeo
        Amici Amin Amoretti Ampère Amsler-Laffon
        an Anand Anant and Anderson
        Andræ André Andreae Andreas Andreessen
        Andrejewitsch Andrew Andrews Angas Ange
        Angelini Ångström Anh Annie an-Nu‘man
        Ansari Anschütz-Kaempfe Anthemius Anthony Antinori
        antiosteoporosis Antoine Anton Antonelli Antoni
        Antonio Antonucci Antoon Anwar AOE
        Appelbaum Appell Appelrath Apple application
        Apt Arago Arbib Archeologist Archer
        Archibald Archie Ardré Arfwedson
        Argand Argyros Arkani-Hamed Armstrong Arndt
        Arnett Arnold Aronhold Arora Arrhenius
        Arrighetti Arseneau Arsenjew Artemjew Arthur
        Artin artists Arturo
        Arzelà as Aschoff Ascoli Ashtekar
        Asker Aslam Aslihan Asperger
        Asplund astronomers Astrophysicist astrophysicists Atala
        Athanase Atiya Atkinson Atleo Attaliates
        Atwater Auenbrugger Auer Auerbach August
        Auguste Augustin Augustine Augustus Avery
        Avogadro Avolio Avram Axon Ayako
        Ayrton Azophi Baader Babai
        Babbage Babinet Bach Bache Bächler
        Bachman Bachmann Backlund Bäcklund Backus
        Badawi Baerwald Baghdadi Bailey Bain
        Bajjah Baker Balaram Baldwin Ball
        Balmer Baltzer Balzani Balzert Banda
        bands Banerjee Banting Bappu Baptiste
        Baptiste Baptiste-Charles-Joseph Baqillani Baqir Bar
        Baran Bárány Barbara Barclay Baril
        Barker Barlow Baron Barratt-Boyes Barrett
        Bartels Bartholomäus Bartoli Basse Battista
        Battuta Bauer Baumann Baumgartner Bavink
        Bayer Bazaine Bear Bearpark Beaton
        Beauclair Beaverbrook Bechtolsheim Beck Becker
        Becquerel Beddington Beecher Beeck Beer
        Beetz Beg Behçet Behlendorf Bélanger
        Belgrado Bell Bellard Belli Bellocchi
        Beltrami Bement Bemer Ben Ben-Abraham
        Benacerraf Benedict Beneke Benischke Benjamin
        Benjamin Bennett Benz Bergen Bergter
        Berkeley Berliner Berman Bernard Berners-Lee
        Bernhard Bernie Bernstein Berthelot Bertin
        Bertini Bertram Bertrand Berzelius Besha
        Bessel Bessières Bestelmeyer Beth Betrugi
        Bettelheim Betti Beurle Beurling Beutler
        Beverly Beyer Beynon Beyrich Bezold
        Bhabha Bhaktivedanta Bhatkar Bhatnagar Bialy
        Bianchi Bibi Biddell Bidwell Bieling
        Bienvenu Biere Bierens Bierstedt Bijl
        Bilal Billet Bimber bin Binet
        Biologist Biot Birchall Biringuccio Birkeland
        Birnbaum Bischofberger Bishop Bittner
        Bjerhammar Bjerknes Black Blake Blakesley
        Blanc Blanchard Blandowski Blaschke Blaserna
        Blasius Blauert Bleher Blemmydes Bloch
        Bloede Blömer Blondel Blondlot Bloodworth
        Blow Blum Bob Bôcher Bode
        Bodenstein Boehm Boehmer Bogdandy Böhler
        Bohlin Bohlmann Böhm-Bawerk Bohn Bohnenberger
        Boie Bois-Reymond Bokhari Boll-Dornberger Bolter
        Boltzmann Bolyai Bolzano Bond Bondar
        Bonnet Booch Book Boole
        Bopp Borchardt Borchert Borg Boris
        Borissowitsch Born Born- Börnstein Borzouyeh-i
        Bosak Bosch Bose Boslough Bossart
        Böszörményi Botto Bottomley Boulos Bouquet
        Bourgelat Bourgeois Bourgeoys Bourne Boussinesq
        Boussingault Bowditch Bowen Bowman Boyce
        Boyd Boyer Boyle Boys Brace
        Brachet Bradley Brandan Brandes Brandt
        Branislav Branly Brant Brashear Brassard
        Bratt Brauer Braun Bravais Bray
        Brébeuf Breguet Breislak Brenner Brent
        Brentano Bresenham Bretschneider Breuer Brewer
        Brewster Brian Brianchon Bricklin Briefs
        Brienza Briggs Brill Brillouin Brin
        Brioschi Briot Bristol Britz Broca
        Brocchi Brock Broder Brodhun Brooks
        brothers Brothers Brown Brownlee Broy
        Brubaker Bruce Brücke Bruckmann Brügge
        Brunel Brunhes Brunner-von Brunnstein Bruno
        Bruns Bry Bryant Bt Bubb
        Buber Bucherer Buchholz Büchi Buchmann
        Buckingham Budach Budiansky Buff Bunjakowski
        Bunker Buquoy Burali-Forti Burch Burdon-Sanderson
        Burg Burgard Burgay Burgdorfer Bürger
        Burja Burkewood Burkhardt Burmeister Burr
        Buschke Bussard Butement Butterworth Büttner-Janz
        Buys-Ballot Buytaert Buzjani by Byrne
        Cabane Cabanis Cade
        Cahn Cai Cailletet Cailliau Caine
        Cairncross Cajori Calder Calhoun Callaway
        Callister Calmette Calvisius Camaterus Cameron
        Camille Campbell Campbell-Howe can Canada
        Canadian Cancrin candidate Canettieri Canguilhem
        Cant Cantor Capilano Capra Caracristi
        Card Cardinal Carey Carini Carl
        Carlebach Carleson Carleton Carlo Carlson
        Carlsson Carmack Carnot Carpenter Carrick
        Carroll Carruthers Cartan Cartier Carucci
        Cäsar Caselli Casey Casorati Cassian
        Castellani Castillo-Chavez Catalan Cathy Catlin
        Catmull Caton Cauchy Cavallo Cayley
        Cecil
        Celebi Çelebi Célestin Celko Celsius
        century Century Cerami Cerf César
        Cesàro Cesi Chabanel Chain
        Chakmakjian Chakraborty Chakravorty Chalfie Chalmers
        Champneys Chand Chandra Chandrasekhar Chang
        Chapman Chappuis Charles Charpy Chasles
        Chastelain Châtelet Chattar Chaudhry Chauvenet
        Chazelles Che Chemist Chemist/Drug Chemistry
        Chen Cherry Chick chief Chilton
        Chin Ching-wu Chi-yun Chladni Chomsky
        Choniades Choniates Chortasmenos Choumnos         Chris Christ Christian Christiansen Christie
        Christoffel Christoffer Christoph Christophe Christopher
        Chrobak Chroust Chrysokkokes Chrysoloras Chu
        Chua Church Chwolson Clah Clapeyron
        Clarence Claret Clark Clarke Claude
        Clausius Clebsch Clement Clément Clément-Désormes
        Clements Clerk Clifford Clifton Cluny
        Clyde Clynes CMM
        Cockayne Cockburn Cocke Coco Codazzi
        Codd Cohen Cohn Colding Cole
        Coles Colin Colladon Colmerauer Colonel
        Commodore Comnena Computer Comrie Conant
        Conrad Constant Constantine-Cyril Constantinople         
        Contreras Converse Conway Cook Coons
        Cooper Copley Corbató Corell Cori
        Coriolis Cormier Cornelius Cornu Corwin
        Cosgrave Costaz Couch Coudres Couette
        Couffignal Cournot Courtial Courtillot Cousin
        Cousteau Coutelle Covert Cox Coy
        Coyne Craig Cramér Crandall
        Crandell Crane Cray Crear Creighton
        Crelle Cremona Creutzfeldt Crick Criegee
        Crivelli Crocco Croft Crofton Crookes
        Crosse Crossharbour Cruveilhier CSC/ASC Culliney
        Cumenge Cummins Cunard Cunningham Curie
        Curiel Currie Curry Curt Curtis
        Curtius Cushman Cutler Cuvier Cyprios
        Czapski Czuber
        Dahl Dahm Dai Dalén Dalibard
        dalla Dallaire Dallas Dally Dalton
        Damietta Dan Dandelin Dandy Dani
        Daniel Danilowitsch Darboux DArch Darcy
        Daria Darley Darwin
        Dase dast Dathe Daudel Dausset
        Davenport David Davidoff Davidson Davies
        Davy Dawood Dawson DComm
        de De Dean Debevec Dedekind
        Deese del Delabarre Delamétherie Delbrück
        della Delpino DeMarco Deming Demonferrand
        Demopoulos Denenberg Denian Denis Denneau
        Denso DePauli-Schimanovich der des Desaguliers
        Descartes Desjarlais Desmond Despretz
        Desvalls Detlef Detlev Deutsch Deville
        Dewdney Dewey Dhaliwal
        Dham di Diamond Dickstein Diderik
        Didymus Died Diels Dienger Diesterweg
        Dieterici Dijkstra Dilger Dillon Dingley
        Dini Dinur Dirac Dirichlet Dirksen
        Dirr Dittrich Divini Dizhou DLitt
        DMSc Dobler doctors Doernberg Dolderer
        Domagk Domenico Dominique Donald Donato
        Dongier Doniach Dopatka Doppler Doreen
        Dorigo Dorn Doty Dotzauer
        Doug Dove Draper Dresler Dressel
        Drobisch Droop Droysen Drude drug
        Druschel Dryander Dryden
        Dudeney Dudoward Duesberg Duff Duhamel
        Duhem Dulong Dumas Duncan Dunn
        Duong Dupin Dupré Dupuis Duraid
        Durham Durrance Durrant Dury Duzheng
        Dvorak Dyck Dye
        Earl early Earnshaw East
        Easton Attar Eberhard Eberhardt
        Ebert Eckel Eckert Eckmiller Ed
        Ed-Din Edessinos Edgar
        Edison Edlén Edlund Edmond Edmund
        Édouard Eduard Edvard Edward Edwin
        Efesios Egertron Eglash Egyed
        Egyptian Ehrenberg Ehrenfels Ehrenfest Ehrinn
        Ehrlich Eich Eichhorn Eichhorst Eigen
        Einstein Eisenlohr Eisenstein Eitel Ekeblad
        Ekman El el-Akkad el-Baghdadi El-Baz
        Eldon Electrical Elijah Elizabeth el-Latif
        Ellegård Ellen Ellis Ellison el-Mallakh
        El-Mashad Elmessiri Elmqvist El-Naggar Elsayed
        El-Sayed Elster Emanuel Emerson Emil
        Émile Emmett Emmons Encarnação Enders
        Enflo Engel Engelbart Engineer Engquist
        Ennemond Enneper Eötvös Eric Erickson
        Ericsson Erik Erman Ernest Ernst
        Ernster Erwin Erxleben Esaias Eschenmayer
        Escherich Eschwege Esmonde Essl Esson
        Eston et Ethel Etrich Ettingshausen
        Ettrich Eugen Eugène Eustachi Evelyn
        Everest Ewerbeck Ewing Exner experienced
        Eyck Faà Fabbroni Fabrizio
        Fabry Fadell Fadlan Fahim Fahlman
        Fakhri Falciani Falck Falk Famous
        Fanning Fano Farabi Faraday faraz
        Farber Fardella Farghani Faris Farkas
        Farrel Farrokh Fauque Féaux Fechner
        Feddersen Fehr Feige Feigenbaum Feigl
        Feilitzsch Feistel Feldman Felix Fellinger
        Felten Fensel Feodosjewitsch Ferchault Ferdinand
        Ferrara Ferrari Ferraris Ferrie Feuerbach
        Feuerlein Feuillée Feyerabend Ficinus Field
        Finch Finger Finke Finsterwalder Firmin
        Firnas Firsoff Fischer Fishman FitzGerald
        Five Fizeau Fjodorow Fjodorowitsch Flaherty
        Fleet Fleischl-Marxow Fleming Fletcher Fleurieu
        Floquet Florens Flory Flower Floyd
        focus Foerster Fogg Foing
        Foley Fontaine Forbes Forgy Forrester
        Förstemann Forsyth Forthomme Fortnow Fossel
        Fossey Foster Foucault Fourier Fowler
        Fox Frances Francesco Francis
        Franck Francoeur François François Frank
        Franke Frankel Frankenheim Frankl Franklin
        Frankston Franz Frattini Fraunhofer Frazer
        Frédéric Frederick Frederik Fredholm Freeden
        Freeman Frege Freiherr Frenet Fresneau
        Fresnel Freud Frick Fricke
        Fridolin Friedlaender Friedman Friedrich Fries
        Friesenhausen Friis Frisch Frischauf Frobenius
        from Fronius Frosch Froude FRS
        Frullani Fu Fuchs Furbach
        Furrer Fuster Fuyu 
        Gaafar Gabler Gaboury Gabriel Gächter
        Gadbled Gadefelt Gaden Gadgil Gaffer
        Gajdusek Galen Galiani Galilei Gallagher
        Gallant Gallese Galois Gambacorti-Passerini Gamma
        Gan Ganjavi Ganot Ganzhorn Ganzinger
        Gaolian Garbiński Garneau Garnett Garnier
        Gaspard Gaston Gates Gauss Gauß
        Gavreau Gay-Lussac Gaza GCB
        Gebelli Gegenbauer Gehrke Gehry
        Geinitz Geiser Geißler Geitel Gemelli
        General geographer Geographical Geometres geomorphologist
        Georg George George-Étienne Georges Gerald
        Gerard Gerber Gergonne Gerhard Gerling
        Germain Gernez Gerono Gerry Gersten
        Gerstner Gervais Gerzon Gesner Gettys
        Ghaboos Ghazali Ghica Ghiorso Ghoneim
        Ghulam Gibbs Gideon Gieseke Gifford
        Gilbert Gilbreth Gilman Giloi Gintl
        Girouard Gitt Giudice Givens Glaisher
        Glan Glantz Glaser Gleick Gleixner
        Glock Gluschkow Glykas Gmachl
        Gobind Goble Goddard Gödel Gohar
        Goher Göhner Golay Gold Goldberg
        Goldstein Golizyn Golz Gompertz Gomperz
        Goodenough Goodfield Goodman Goodwin Göpel
        Gordan Gordon Gorgani Gorini
        Gorrie Gosling Gosnell Gösta Gottfried
        Gottlieb Gould Goupil Goursat Gouy
        Grace Grady Graefe Graetz Gräffe
        Graffi Graham Gram Graßmann Graves
        Grawe Grayson Graziano Green Greenaugh
        Greenberg Greene Greenhill Gregoras Gretschel
        Griesbach Griess Grigorjewitsch Grilleau Grmek
        Gröbner Grodzinsky Gross Grossberg Grosseteste
        Grotthuß Grunert Grünwald Gruson Gudermann
        Guérin Gugler Guha Guillaume Guillemin
        Guinier Guldberg Gullstrand Gumlich Gunanoot
        Günther Guo Guozhi Gustaf Gustaf
        Gustafson Gustav Gustave Guthrie Guy
        Guye Gwynne-Vaughan Haan
        Haas Haast Habachi Haber Habert
        Habibie Hachette Hacquet Hadamard Hadermur
        Hadfield Hagenbach-Bischoff Hahn Hairston Hajjāj
        Hakim Hales Halid Hall Hallaschka
        Hallowes Hallwachs Halphen Halsted Ham
        Hamadani Hamaker Hamdani Hameed Hamel
        Hamid Hamilton Hammer-Purgstall Hammond Hanafi
        Hang Hanganu Hanifa Ḥanīfa Hankel
        Hann Hannibal Hans Hansen Haq
        Haque Harawi Harcourt Harding Harkness
        Harnack Harold Harper Harris Harrison
        Harry Hart Hartland Hartmann Hartner
        Hartwell Harvey has Hasan Hasenöhrl
        Haskins Hass Hassan Hassanein Hasselmo
        Hassenfratz Håstad Hastings Hauber Hauck
        Hayan Hayek Hayes Haytham Hayyān
        He Heather Heaviside Heawood Hector
        Heeren Heffter Hegazi Heiberg Heider
        Heikal Heine Heinrich Heintz Heis
        Heisenberg Heliopolis Hell Heller Hellmann
        Hellwig Helm Helmert help Hemdan
        Heng Henize Henle Henneberg Hennert
        Henri Henrici Henrik Henry Hensel
        Hensley Herapath Herat Herbert Herbst
        Herforth Herglotz Hermann Hermes Hermite
        Herrmann Hershey Hertz Hess Hessaby
        Hesse Hessel Hessenberg Hettner Heun
        Heuser Heywood Hierholzer Higgins Hilbert
        Hilferding Hill Hillaire Hillenkamp Hillman
        Himstedt Hinrichs Hinrichsen Hinton Hippocrates
        Hirn Hirsch Hirst his historian
        historians Historiography Hittorf Hjelmslev Hobson
        Hockham Hoeflin Hoffmann Hofmann Hofmeister
        Hoge Hội Hoissen Holborn Hölder
        Holland Hollander Hollywood Holm Holmboe
        Holmes Holtz Homer Hoodbhoy Hoover
        Hopkins Hopkinson Hopper Hora Hörmander
        Hornaday Horne Horner Horsley Hörz
        Hosler Hough Hovanes Howard Hsu
        Hu Huang Hubal Hubert Hübner
        Hud Hudak Huggins Hugh Hugoniot
        Hull Hülße Hultz Humbert Humboldt
        Hunter Hurley Hurrelmann Hurst Hurwitz
        Husayn Husband Hussain Hussein Husserl
        Huth Hyde Hyrtl i I
        ibn Ibn Ibrahim Ibrāhīm Idrisi
        Ignatz Iles Ilyas Imad
        Imam Imhof Immanuel in In
        Inderjit information Information Inoué Interio
        introducing invented Iqbal Irene Irina
        Irwin Isa Isaac Isaacs Isadore
        Isenkrahe Ishaq Ishāq islam Islam
        Islamic Isma‘il Ismail Ivanovitch
        Ivar Ivory Iwanowitsch Iyer Izaak
        Izzy Jaber Jābir
        Jack Jacob Jacobi Jacobs Jacobson
        Jacques Jacquin Jäger Jahiz
        Jain Jakob Jakosky Jakowlewitsch Jalaleddin
        James Jamin Jamshīd Jandera Janet
        Jason Jaumann Javan Jawhari Jay
        Jayant Jayyani Jazari Jazla Jean
        Jeanne Jedlik Jeffrey Jeffreys Jegorowitsch
        Jemison Jenkins Jenness Jennifer Jensen
        Jerrard Jessica Jhoti Ji Jiadong
        Jiazhen Jiazheng Jim Jinliang Jiuzhang
        Joel Jogues Johal Johan Johann
        Johannes Johansson John Johnson Johnston
        Johnstone Joliot-Curie Jolly Jonas Jones
        Jonquières Jordan Jöreskog José Josef
        Joseph Joseph-Armand Joule Jouzel 
        Jubb Julianus Julien Julius July
        Jun Jung Jürgen Jusuf
        Kadich Kaempfer Kagan Kakodkar
        Kalam Kalko Kallenberg Kallmann Kalm
        Kamal Kamel Kamerlingh Kāmil Kämtz
        Kane Kanfer Kanner Kantakouzenos Kao
        Kaplan Kaprekar Karaji karak Karas
        Kardar Karl Karla Karmarkar Károly
        Karoui Karsten Kashani Kasner Kaspar
        Kassem Kastner Kateri Kaufmann Kaul
        Kavka Kawaoka Kayser KBE
        Kearton Keck
        Keeler Keeling Keil Keith Kekulé
        Kellner Kelly Kelsen Kelvin Kempe
        Kempelen Ken Kenneth Kenny Kent
        Kerékjártó Kerimov Kermani Kerr Kervran
        Keshia Kessler Keyser Khaldun Khalil
        Khalili Khan Khankhoje Khan-Mayberry Khaseb
        Khatima Khatsahlano Khayyám Khazini Khorana
        Khorasan Khordadbeh Khwarizmi Khwārizmī Kidson
        Kiepert Kilbourne Killian Killing Kils
        Kim Kincaid Kindi King Kingdon
        Kinkelin Kinnamos Kinnersley Kircher Kirchhoff
        Kirkman Kirschstein Kitab Klawdijewitsch Klebs
        Klein Klemenčič Kloor Klump Kneser
        Knoblauch Knoch Known Knudsen Köberle
        Kobilka Koch Koenig Koenigsberger Koepsel
        Köhler Kohlrausch Kohn Kohnen Kolberg
        Kölreuter Kompfner König Kopans Köppen
        Korbuly Korkin Körner Korselt Korteweg
        Köstlin Kovalevskaya Kowalewskaja Kraft Kramer
        Krauss Krauß Krauter Krazer Krebs
        Kress Kricfalusi Kristelli Krochmal Kronecker
        Kronke Krylow Kubach Küch
        Kuczynski Kugler Kuhl Kuhn Külp
        Kumar Kummer Kundt Kuo Kurlbaum
        Kussmaul Kuwabara Kwang Kwolek Kyan
        Labban Lacroix Lacy
        Ladislav Ladwig Lafontaine Lafresnaye Laguerre
        Laidlaw Laisant Laitman Laiyan Lal
        Lalande Lallemand Lallemant Lamarck Lamarr
        Lamb Lamé Lamm Lamont Lampe
        Lamy Land Landauer Landell Landgraf
        Landsberg Landsteiner Lane Lang Langbein
        Lange Langenmantel Langguth Langley Langmuir
        Langsdorf Langsdorff Lanpo Lans Lanzavecchia
        Laplace Lardner Larmor Larry Lassell
        Laßwitz Latimer Latin Laubier Launhardt
        Laurent Lautmann Laval Lawrence Lazarsfeld
        leader Leamington Lebanon Lebedew
        Lebesgue Lecher Ledley Lee Lefroy
        Legendre Leger Léger Lehmann Lehmus
        Leibniz Leiste Lejeune Lemnios Lemoine
        Lenard Lennard-Jones Lennox Lenoir Lenormand
        Lenz Leon Léon Leonard Léonard
        Lerch Leroux Lersch Leslie Lévy
        Lewis Lhuilier Li Liao Libri
        Liceti Lichtenberg Lie Liebenthal Liebig
        Liebson Liedtke Liénard Lightfoot Lilienthal
        Lilly Linda Lindelöf Lindemann Lindo
        Lindqvist Lindsay Linnaeus Lino Lionel
        Liouville Lioy Lippmann Lipschitz Lis
        Lisiecki Lisker Lisle Lissajous
        Listing Liu Ljapunow
        Lloyd Lo Lobatschewski Locard Lochs
        Lodge Loewenherz Loewi Loewy Löffelholz
        Logan Lohman Lommel Loomis Lord
        Lorentz Lorenz Loschmidt Louie Louis
        Louise Louis-Hippolyte Louis-Joseph Love Lovelace
        Lovering Löwdin Löwenstern-Kunckel Lübsen Lucas
        Lucien Ludvig Ludwig Luebbers Luhmann
        Luís Lumer Lummer Lundmark Lüroth
        Lux Lwowitsch Lykites Lykken Lyle
        Lymburner Lyon MacCullagh MacDiarmid
        Macdonald Macfarlane Mach Machura Mack
        MacKay Mackenzie Maclaurin MacLean MacMahon
        Macquorn MacWhinney Madan Madic Madison
        Maestlin Magister Magnus Mahalanobis Mahani
        Mahkan Mahmoud Mahmud Mahomet Mainardi
        Mairan Majid Major Majriti Malaise
        Malherbe Mallard Malmstén Malus Mangoldt
        Mansuète Mansur Manuel Mao Maqrizi
        Marburger Marc Marcellino March Marcus
        Margaret Marguerite Margulis Maria Marie
        Markow Marmur Marrakushi Marsh Marshall
        Marth Martin Martin-Löf Marum
        Marwazi Marx Mary Maryanoff Mascart
        Maschke Mash Mashelkar Masihi
        Masquelier Masʾūd Masudi Masuya Matar
        Mataré Mathematical Mathematician Mathew Mathias
        Mathieu Mathur Matteucci Matthaeus Matthew
        Matthews Matthiessen Maud Maude Mauderli
        Maududi Maupertuis Maurice Maury Mawardi
        Max Maximilian Maximowitsch Maxwell Mayer
        Mayr  McCafferty
        McCarthy McCarty McClintock McCollough McCormick
        McCrae McFarlane McGaugh McIndoe
        McKubre McLaughlin McLean McNab McNaughton
        Mebel Medicinal Mehdi Mehler Mehmke
        Meidinger Meier Meighen Meinong
        Meissel Meitner Mejdell Melde Melitene
        Mellin Melloni Melveger Mendelssohn Mendenhall
        Mengchao Menger Ménière Merck Merkel
        Merlin Merritt Mertens Mervyn Meslin
        Mesmer Messerschmidt Metallurgical Metochites Metzner
        Meucci Mewburn Meyer Michael Michailowitsch
        Michel Michelson Micura Mikros Miletus
        Millard Miller Milne-Edwards Milner Minding
        Mindlin Minkowski Mir Mirzakhani Mises
        Miskawayh Mitchel Mitchell Mitja Mittag-Leffler
        Mitterhofer Möbius Mohammad
        Mohammed Mohmand Mohsen Moira Molecular
        Molien Moll Moller Mollet Mollier
        Mollweide Monachos Monaco monarchs Monge
        Monika Monique Monod Montgomery Montmor
        Moore Moosbrugger Morera Morgagni Morgan
        Morgenstern Moriarty Morin Moritz Morley
        Moro Morrison Mortimer Moscati Moschopulus
        Moser Mosharafa Mosher Mossotti most
        Motter Motwani Moura Mousharafa Moussa
        Moustafa Mouton Mozer MSM
        Muhammad Muir Müller Mullins Munke
        Munqidh Munro Murad Murphy Murray
        Musa Mūsā Musabayev Musgrave Musharafa
        musicians Musivand Muslim Muszaphar
        Myron Mystic-philosopher 
        Nabatiye Nagel Nahanee Nahar Nahavandi
        Nahum Nappi Naqi Naqvi Narasimha
        Narayana Nardelli Narlikar Nasawi Nason
        Nasr Nasser Nat Nath Nathan
        Nathusius Natterer Nau Naumann Navier
        Nayfeh Nayrizi nd Near Nebel
        Negrelli Neil Nell Nelson Neophytos
        Netravali Netting Netto Neugebauer Neuman
        Neumann Neumayer Neuner Neurath new
        Newcomb Newhook Newton Nguyen-Huu Nichola
        Nicholas Nichols Nicol Nicolai Nicolas
        Nicollet Niger Nikolajewitsch Nishaburi no
        Noack Noailles Nobel Nobili Noël
        Noether Nolfi Noll Nordenskiöld Nordmark
        Norman Nörrenberg Norris North Northrop
        North-West Norton Noulet Nowak Nuclear
        Nurun Nuu-chah-nulth Nyberg Nye 
        Obermaier
        Odlanicki Oettingen Oettinger of
        Ogilvie Ohm Oliver
        Olivi Olov Olovolos Olshansky Olszewski
        Oltmanns on ONB
        one Onnes OOnt Oppitz OQ
        or Orchard Oriental Orshansky Ørsted
        Ortmann Osann Osgood Ossian Ostell
        Osterloh Ostorlabi Ostrach Ostrogradski Ostry
        Otte Otto Ottokar Ottolini Öz
        Paalzow Pachymeres Packard
        Padé Page Painlevé painters pakistan
        Pal Palágyi Palay Palermo Palestinian-American
        Palmgren Palmieri Pandey Panitz Pantone
        Paoletti Papperitz Parascandola Pariser Parish
        Parke Parker Parrot Parseval particle
        Particle Pascal Pasch Pasteur Patricius
        Patrikios Pätsch Patterson Paul Paul-Émile
        Pauli Paull Pausch Payette PC
        Peacock Peakall Peano Pearkes Pearson
        Peckolt Péclet Pedersen Pediasimos Peijian
        Peirce Peltier Penninger Pentland Penyngton
        Pepagomenos Perkins Perlis Perlovsky Pérot
        Perrin Persian personalities Perutz Pete
        Peter Peters Petersen Petit Petr
        Petrina Petrini Petter Pettit Petzval
        Peyton Pezzo Pfaff Pfaundler Pfefferle
        Pfeiffer Pferd PhD Philip Philipp
        Philippe Phillip Phillips Philoponus Philosopher
        Phong Photius Phragmén physician physicist
        Physicist Picard Pichon Pichot Pickel
        Pickering Pictet Piddington Pierce Pierpont
        Pierre Pierre Piers Pike Pinart
        Pincherle Pineo Piola pioneers Pirquet
        Pisa Pisani Pisidis Pispers
        Pitman Pixii Plana Planck Planté
        Planudes Plateau Platen Playfair Pleijel
        Plendl Plötner Plücker Pochhammer Pockels
        Poczobutt Podolynskyj Poduska Poggendorff Pohl
        Poincaré Poinsot Point Poiseuille Poisson
        Poivre Pokrajac Pol Polhem Poli
        Polyakov Polycarp Pona Poncelet Pope
        Popow Poppe Popper Porezki Porges
        Porsche Porta Pösch Poste Postel
        Potrykus Potts Pouillet Pourmand Power
        Powers Poynting Prabhupada Prasse Pratt
        Pregl Prem Prescott Preston Prévost
        Pribram Price Priestley primary Pringsheim
        Prinz Priscu Probstein Prodi Prodromos
        Professor Proteus Prout Prym Psellus
        Pu Puch Puiseux Pullman Puluj
        Pupin Purity Qadeer Qavameddin Qazvini
        Quélet Quevedo Quincke
        Raabe Rabban Rabdas
        Rabl Radandt radio Radon Raghava
        Rahman Ralston Ramachandra Ramachandran
        Ramakrishnan Raman Ramanujan Rampone Ramsayer
        Ramsey Ramsoomair Randall Randles Randolph
        Rangadhama Rank Rankine Ranvier Rao
        Raoult Raper Rapley Rapoport Raps
        Rashid Raskin Rattenbury Rayhān Rayleigh
        Raymond Razdan Réaumur Rebellion 
        Reber Rechtschaffen Recknagel Red Reda
        Reddy Reece Rees Reginald Regnault
        Reich Reick Reiff Reinhold Reis
        Reiss Reitlinger religions Remez Ren
        René Rescinded Reski Resnick Ressel
        Reuss Reye Reynolds Rhodes Rhyne
        Ribbentrop Ricci-Curbastro Richard Richelot
        Richmond Richter Richthofen Rick Rickard
        Riddell Ridker Ridwan Riecke Riedl
        Riefler Riemann Rieß Rife
        Righi Ringel Rinner Rittenhouse
        Ritter Ritz Riva-Rocci Rive River
        Robb Robbins Robert Roberts
        Robinet Robinson Rocco Roch Rock
        Roden Rodrigues Rodriguez-Iturbe Rodwell Roger
        Rogers Rogowski Rohn Rohr Romagnosi
        Romano Roméo Ron Röntgen Rood
        Rosa Rosanes Rösch Rosemary Rosen
        Rosenhain Rosin Rosnay Ross Rossby
        Rostam Roth Rouché Rous Rouse
        Routh Roux Rowan Rowland Roy
        Royal Rubens Rudbeckius Rudio Rudolf
        Rudolph Ruffin Ruffini Rugg Ruggiero
        Rumpler Runge Ruoff Rusk Russell
        Rustah Rutherford Ruzicka Rydberg s
        Saalschütz Sabieh Sabine Sachs
        Sachsen-Weimar-Eisenach Sadashiv Sadegh-Zadeh Sadi Sadiq
        Saduq Saeed Safdie Saghani Saha
        Sahba Sahl Sahni Said
        Saint-Venant Sajad Salam Salcher Salinger
        Salisbury Salman Salmon Salomo Salomon
        Saltzman Salviati Sam Samantha Samawal
        Samudrala Samuel Samuelian Sandberger Sanders
        Sandford Sangro Sanli Sarabhai Sarasin
        Sarrabat Sarrus Saud Savart Saverio
        Saxton Sayyid ScD ScDMil
        Schaeffer Schäfer-Korting Schafhäutl Scharrer Scheel
        Scheele Scheffers Scheffler Scheidel Schering
        Scherk Schilling Schläfli Schlegel Schlesinger
        Schlick Schlögl Schlömilch Schmidt Schmitt
        Schneider scholar Scholar Schönflies Schore
        Schott Schottky Schoute Schrader Schröder
        Schrödinger Schröter Schrötter Schubert Schukowski
        Schultz-Hencke Schumow Schumpeter Schur Schuster
        Schwabe Schwartz Schwarz Schwarzkopf Schwarzschild
        Schwehm Schweigger Schweikart Schwerd Scott
        Sealy Seaney Searle Sebastian Sébastien
        Second Secretary section see See
        Seebeck Seelman Seelmann-Eggebert Seely Sefström
        Segner Segre Seidel Seinfeld Seliwanow
        Sellmann Sellow Selwyn Selye Seminara
        Semmelweis Semple Sen Senefelder senior
        Serafin Seraji Sergejewitsch Serret Servais
        Seth Sewid Seykota S-H Shākir
        Shalom Shankar Shanks Shanlan Sharif
        Sheila Shermer Shettles Shetty Shihkao
        Shirazi Shonglin Short Shu-hua Shujā
        Shukla Shukor Shull Shuster Siacci
        Sibener Siddiqui Sidney Siegbahn Sigismund
        Sigmund Sijzi Sikelos Silberschlag Siliciano
        Sim Šimerka Simon Simon Simonds
        Simpson Sina Singer Singh Sinsteden
        Sir Sirin Sixun Slobodkin Small
        Smith Smoluchowski Snell Śniadecki Sohncke
        Sokal Solander Soldner Solotarjow SOM
        Somerville Sommaja Sommer Sömmerring Song
        Sorby Soret Spallanzani Spangler Spann
        Sparks Spaun Spertzel Spiegelman Spottiswoode
        Sprengel Stäckel Stahl
        Stampfer Stan Stanfield Stanhope Stanley
        Stanton Starkey Starzl States Staude
        Staudt Stawell Stebbins Steere Stefan
        Steglich Steiner Steinheil Steinitz Steinmetz
        Stepanowitsch Stephan Stephen Stern Sternberg
        Stetter Steve Steven Stevens Stewart
        Stickelberger Stieltjes Stirling Stoecker Stokes
        Stoletow Stolz Stone Stoney Størmer
        Stott Stowell Stradonitz Streintz Stresemann
        Strouhal Strutt Stuart Study Stulić
        Sturgeon Sturm Styles Subbarao Subra
        Succow Sue Sufi Suleyman Sultan
        Summers Sung-Hou Superti-Furga Süring Suryal
        Svedberg Swami Swan Swarup Sweeney
        Swetnam Sydney Syed Sykes Sylow
        Sylvester Systems Szarvassi Szep 
        Tabari Tabib Tabrizi Tahir Tait
        taken Tamimi Tammann Tank Tannery
        Tardieu Tāriq Taurinus Tawfik Taylor
        Taymiyyah Teixeira television Temple Templeton
        Ten Tenchini Tengmalm Terry Tesla
        Tessmann Tetrode th Thaer Thalén
        Thanikaimoni the The Theimer Theodor
        Theodore Theophilus Theorell Theoretical Thérèse
        Thessalonica Thévenot Thibaut Thiele Thiéry
        Thilorier Thirsk Thom Thomae Thomas
        Thompson Thomson Thon Thorp Thuan
        Thue Thuma Tiedjens Tietze Tillberg
        Tim Timberell Timothy Tinsley
        Tisserand to Tobias Todhunter Toepler
        Tolba Tolver Tommy Tordoff Torres
        Torricelli Tosti Townsend Tralles traveler
        Treadwell Trebizond Trentel Trésaguet Treviranus
        Triclinius Trist Trouton Trudel Truetttley
        Tryggvason Tschebyschow Tseng Tsien Tsou
        Tufail Tường Turk Turner Turowicz
        Turton Tusi Tuve Tuzo Tyndall
        Ude Ulbricht
        Ulrich Umpfenbach Umpleby Underwood Unger
        United Upton Uqlidisi Urdi Usmani
        Uvarov uz-Zaman Vafa Vahlen
        Val Valier Vallisneri Valsamon van
        Van Varshney Vaschy Vatvat VC
        Veillon Veranzio Verdet Verhulst Vernon
        Veronese Verrier Verschaffelt Vessiot VI
        Victor Vidius Vieillot Vietoris VII
        Villard Violle Virchow Viskanta Visvesvaraya
        Vitullo Vo-Dinh Voelkner Vogel
        Voigt Vokes Volkman Volkmer Vollmer
        Volterra voluminous vom von Vonderlinn
        Voss Vries Vryennios Vyzantinos Vyzantios
        Waals Wachter Wade Waetzmann
        Wafa Wagih Wagman Wagner Wagner-Jauregg
        Wahab Wai-Ling Waismann Walckenaer Wald
        Walenta Walfrid Walker Wallace Wallenberg
        Waltenhofen Walter Walton Waly Wang
        Wangerin Wani Wansink Wantzel Warburg
        Ward Warner Warwick Wassiljewna Waterston
        Watson Watt Wattenberg Wattenwyl Watzlawick
        Weber Webster Wegener Wehnelt Weibull
        Weierstraß Weihan Weingarten Weinhold Weininger
        Weir Weisbach Weiss Weisskopf Weiszmann
        Wei-zang Welbourn Welker Wellington Wells
        Welsbach Welskopf-Henrich Wen Wendell Wendt
        Wenhao Wenström Wentworth Wentzel Wenzhong
        Werbos West Westbrook Westphal Weyer
        Weyr Whalen Wheatstone Wheeler Whitbread
        White Whitlow Whitney Wickner Wicks
        Widdowson Widnall Wiedemann Wiegand Wieghardt
        Wien Wiener Wiese Wieser Wijthoff
        Wikipedia Wilbanks Wilbur Wild Wilder
        Wiley Wilfred Wilhelm Wilkins Wilkinson
        Willard William Willis Williston Willman
        Willson Wilson Wiltheiss Wilton Wiman
        Wingquist Winkelmann Winkelstein Winkler Winslow
        Winter Wise with Withers Wittgenstein
        Witting Wlassak Woese Wold Wolf
        Wolff Wolffgramm Wolfgang Wolfrum Wolfskehl
        Wollaston Wolstenholme Wong-Staal Wood
        Woodhouse Woodruff Woods Woodward Woolsey
        Wöpcke Woronoi Worpitzky Wratt Wright
        Wrobel Wróblewski Wronski wrote
        Wu Wüllner Wurman Würschmitt Wushmgir
        Wybe Xaver Xianghua Xiantu
        Xiaogang Xijin Ximing Xing
        Xitao Xuan Xuejing Yafeng
        Yang Yaruss Yazami Yazdi Yazid
        Yeates Yener Yeo Yingxing Yize
        Yockey Yogore Yongzhi You Young
        Yousaf Yu Yuen Yuhanna Yunus
        Yusef Yusuf Yūsuf Yves 
        Zacharias Zāda Zadeh Zahn Zahran
        Zahrawi Zakerian Zamboni Zamecnik Zantedeschi
        Zayn Zehnder Zeilinger Zeller Zeuthen
        Zevelinos Zewail Zhan Zhen Zhengtang
        Zhongcheng Zhongjian Zhongli Zhou Ziaur
        Zijerdi Zillmer Zillur Zindel Zindler
        Zippe Ziyuan Zoch Zöllner Zonaras
        zoologist Zöppritz Zoretti Zsigmondy Zuberbier
        Zuckermandel Zuhr Zülicke Zwicker)


define %game-state '() ;; alist for games: '((id (playtime-seconds . seconds) (profiles (juli (explain 12) (fast-talk 12) (fight 6)))))
define : game-state
    if : null? %game-state
         . game-state-initial
         . %game-state

define : game-state-set! state
    set! %game-state state
define : game-state-scene . states
    ##
        tests
            test-equal 'first-encounter
                cdr : game-state-scene game-state-initial
    if : null? states
        assoc 'scene : game-state
        assoc 'scene : car states
define : game-state-scene-set! scene
    set! %game-state : alist-cons 'scene (procedure-name scene) : game-state
define : game-state-key
    let : : key : assoc 'key : game-state
        if key
            cdr key
            . #f
define : game-state-name
    let : : name : assoc 'name : game-state
        if name
            cdr name
            . #f
define : game-state-key-set! key
    set! %game-state : alist-cons 'key key : game-state
define : game-state-name-set! name
    set! %game-state : alist-cons 'name name : game-state
define : name->key name
    string-downcase
        string-filter char-set:ascii name
define : game-state-init!
    set! *random-state*
        random-state-from-platform
    set! %game-state
        alist-cons 'key
            name->key
                string-append
                    list-ref first-names : random : length first-names
                    . "-"
                    list-ref last-names : random : length last-names
            game-state

define %data-folder
    string-join `(,(getenv "HOME") ".local" "share" "dryads-wake") file-name-separator-string
define : save-state filename
    when : not : file-exists? %data-folder
        mkdir %data-folder
    let : : port : open-output-file : string-join `(,%data-folder ,filename) file-name-separator-string
        write : cons 'game-state-version-0 : game-state
            . port
        close port
define : load-state filename
    let : : port : open-input-file : string-join `(,%data-folder ,filename) file-name-separator-string
        let : : first-sexp : read port
            cond
                : equal? 'game-state-version-0 : car first-sexp
                  game-state-set! : cdr first-sexp
define : game-states
    scandir %data-folder



;; Game logic helpers
define : profile-ability-score state profile-name ability
    . "Get the ability for the given profile."
    ##
        tests
            test-equal 12
                profile-ability-score '((profiles (juli (explain . 12))))
                    . 'juli 'explain
    cdr : assoc ability : cdr : assoc profile-name : cdr : assoc 'profiles state

define : profile-state profile-name
    . "Get the profile for the PROFILE-NAME."
    cdr : assoc profile-name : cdr : assoc 'profiles : game-state


define : increase-ability-probabilistic profile ability
    . "Use the cost mechanic of 1d6 without actually tracking costs: if it costs 3 points to increase an ability, increase it with 33% probability."
    define state : game-state
    define score : profile-ability-score state profile ability
    define cost : max 1 : floor/ {score - 6} 3
    when : = 0 : random cost
        let*
            : profiles : cdr : assoc 'profiles state
              profile-value : cdr : assoc profile profiles
            set! profile-value
                alist-cons ability {score + 1} profile-value
            set! profiles
                alist-cons profile profile-value profiles
            set! state
                alist-cons 'profiles profiles state
            game-state-set! ;; TODO: this is a memory leak. Need to cleanup duplicates.
                . state
            when : assoc 'player-character profile-value
                say-lines : : ,(color 'white) the ,ability score of ,profile increased from ,score to ,(profile-ability-score state profile ability) ,(color #f)

define : challenge profile1 profile2 ability threshold
    define state : game-state
    define score1 : profile-ability-score state profile1 ability
    define score2 : profile-ability-score state profile2 ability
    increase-ability-probabilistic profile1 ability
    increase-ability-probabilistic profile2 ability
    check score1 score2 threshold

define : prologue
    Enter : Old One :role narrator
    
    Old One :eerie
        When the world was young
        lived in the trees
        a dryad from
        the hidden seas.
    
    Old One
        Then humans came,
        logged for their hold
        the dryad lived on
        dried and cold.

    Old One
        But when new life
        grows in the wood,
        her spirit wakes,
        no longer good.
        The seas are close again.    

define : load-game
    define states
        remove : λ (x) : string-prefix? "." x
            game-states
    cond 
      : null? states
        Print
            No save games found. Starting new game.
            ,(first-encounter)
      else
        load-state
            list-ref states
                1-
                    string->number
                        ask
                            map : λ (filename) `(,filename)
                                . states
        let : : scene : game-state-scene
            if scene
                : module-ref (resolve-module '(dryads-wake)) : cdr scene
                Print
                    No save point found. Starting new game.
                    ,(first-encounter)


define : welcome-menu
    define states
        remove : λ (x) : string-prefix? "." x
            game-states
    if : null? states
        Choose
            : new game
              ,(first-encounter)
            : show prologue
              ,(prologue) ,(welcome-screen)
            : exit
              We hope you enjoyed our game!
        Choose
            : new game
              ,(first-encounter)
            : load game
              ,(load-game)
            : show prologue
              ,(prologue) ,(welcome-screen)
            : exit
              We hope you enjoyed our game!


define : title-screen
    Print
        Welcome to
        ""
        ~~~ Dryads Wake ~~~
        ""
        A game of uncertain
        choices & dialogue.


define : welcome-screen
    Enter : Old One :role narrator
    
    Old One
        I am your companion in this story.
        Where do you want to go?

    welcome-menu


define : first-encounter
    Enter : Juli Fin :profile juli
            Melter Lark :profile melter
            Rooted Breeze :profile dryad
    
    Print
        Please choose your name
    game-state-init!
    game-state-name-set! : read-line
    game-state-key-set! : name->key : game-state-name
    game-state-scene-set! first-encounter
    save-state : game-state-key
    Print
        Welcome ,(game-state-name)!

    Juli Fin
        Finally we have our own home!
    
    Melter Lark
        It took long enough.
    
    Juli Fin
        And it is moist for sure.
    
    Melter Lark
        I will dry it out.

    Rooted Breeze :eerie
        My slumber breaks
        my mind awakes
        who are you strangers
        in my home?
    
    Choose
        : explain
          ,(explain-your-home)
        : fast-talk
          ,(fast-talk-the-dryad)
          

define : fast-talk-the-dryad
    Enter : Juli Fin :profile juli
            Old One :role narrator
    
    Juli Fin
        We’ve bought this house.
        It will be full of light and heat,
        you’ll be happier in the woods.

    let : : succeeded : challenge 'juli 'dryad 'fast-talk 3
      cond 
        succeeded
           Old One
               ,(color 'green) You succeeded. ,(color #f)
           the-groove-lives
        else
           Old One
               ,(color 'red) You failed. ,(color #f)
           haunted-house


define : the-groove-lives
    Enter : Rooted Breeze :profile dryad
    game-state-scene-set! the-groove-lives
    save-state : game-state-key
    Rooted Breeze
        I will move into the floor,
        bring the plank into the forest
        and I will leave you be.

define : haunted-house
    Enter : Rooted Breeze :profile dryad
    game-state-scene-set! haunted-house
    save-state : game-state-key
    Rooted Breeze
        No fire will take hold in this house,
        and it is you and your people who will leave!
    
define : explain-your-home
    Enter : Juli Fin :profile juli
            Old One :role narrator
    
    Juli Fin
        I am Juli. We just got this house.
        We mean you no harm.
        Tell us what you need so we can live together in peace.
    
    let : : succeeded : challenge 'juli 'dryad 'explain 3
      cond 
        succeeded
           Old One
               ,(color 'green) You managed to convince Rooted Breeze. ,(color #f)
           kindred-house-dryad
        else
           Old One
               ,(color 'red) You failed to convince Rooted Breeze. You will have to fight. ,(color #f)
           fight-the-dryad

define : kindred-house-dryad
    Enter : Rooted Breeze :profile dryad
    game-state-scene-set! kindred-house-dryad
    save-state : game-state-key
    Rooted Breeze
        I am Rooted Breeze,
        held captive for centuries.
        I need water at my core.
        Build clean water in the back,
        and I will protect your home.
        ,(color 'green) Rooted Breeze becomes your kindred house dryad ,(color #f)

define : fight-the-dryad
    Enter : Rooted Breeze :profile dryad
            Juli Fin :profile juli
            Melter Lark :profile melter
    if : check 6 18 3
         Rooted Breeze
             You will suffer for this!
             ,(color 'red) gained dryad essence ,(color #f)
             ;; TODO: store state
         Rooted Breeze
             You tried to fight and you lost.
             You are mine now, and you will pay! 
             ,(color 'red) Takes Melter into the woods ,(color #f)
             ;; TODO: store state


define : help args
    format : current-output-port
           . "~a [-i] [--help | --version | --test]\n"
           first args

define %this-module : current-module
define : test
  doctests-testmod %this-module
  game-state-init!
  save-state : game-state-key
  load-game
  ;; welcome-menu ;; hack: use to jump directly to the part I’m working on right now. Also setup initial state to test here.

define : final-action? args
   if {(length args) > 1}
     cond 
       : equal? "--help" : second args
         help args
         . #t
       : equal? "--version" : second args
         format : current-output-port
                . "~a\n" version
         . #t
       : equal? "--test" : second args
         test
         . #t
       else #f
     . #f


define : main args
    define states
        remove : λ (x) : string-prefix? "." x
            game-states
    when : not : final-action? args
         title-screen
         when : null? states
             prologue
         welcome-screen

