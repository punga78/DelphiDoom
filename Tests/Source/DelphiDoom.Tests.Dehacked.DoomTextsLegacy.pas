{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the texts of Doom - the old variables of d_englsh      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Dehacked.DoomTextsLegacy;

{$I DelphiDoom.Tests.inc}

interface

type
  /// <summary>
  ///   The old mechanism of the texts of Doom, before issue #278, copied mechanically from the base commit
  ///   18543b073: the variables of IdTech1\Doom\d_englsh.pas (declarations taken as they were) and the
  ///   DEH_AddString calls of IdTech1\Doom\deh_main.pas that pointed to them (name, address, in the same order)
  /// </summary>
  TLegacyDoomTexts = class sealed
  public
    type
      /// <summary>A variable of the old d_englsh, by name</summary>
      TVariable = record
        Name: string;
        Text: PString;
      end;

      /// <summary>
      ///   A DEH name of the old deh_main and the variable it changed; Run is the number of the run of consecutive
      ///   entries of d_englsh in the old table (0: QUITMSG, 1: the messages of the HUD, 2: the others)
      /// </summary>
      TEntry = record
        Name: string;
        Text: PString;
        Run: Integer;
      end;
  public
    /// <summary>The 153 variables of the old d_englsh, in the order of the declarations</summary>
    class function Variables: TArray<TVariable>; static;
    /// <summary>The 152 entries of the old deh_main that pointed to a variable of d_englsh, in their order</summary>
    class function Entries: TArray<TEntry>; static;
  end;

implementation

// The declarations of the old d_englsh, as they were (base 18543b073)
//
// D_Main.C
//

var
  D_DEVSTR: string =
    'Development mode ON.' + #13#10;
  D_CDROM: string =
    'CD-ROM Version: Doom32.ini from c:\doomdata' + #13#10;

//
//  M_Menu.C
//
  PRESSKEY: string =
    'press a key.';
  PRESSYN: string =
    'press y or n.';

  QUITMSG: string =
    'are you sure you want to' + #13#10 +
    'quit this great game?';

  LOADNET: string =
    'you can''t do load while in a net game!' + #13#10;

  QLOADNET: string =
    'you can''t quickload during a netgame!' + #13#10;

  QSAVESPOT: string =
    'you haven''t picked a quicksave slot yet!' + #13#10;

  SAVEDEAD: string =
    'you can''t save if you aren''t playing!' + #13#10;

  QSPROMPT: string =
    'quicksave over your game named' + #13#10 + #13#10 +
    '''%s''?' + #13#10;

  QLPROMPT: string =
    'do you want to quickload the game named' + #13#10 + #13#10 +
    '''%s''?' + #13#10;

  SNEWGAME: string =
    'you can''t start a new game' + #13#10 +
    'while in a network game.' + #13#10;

  SNIGHTMARE: string =
    'are you sure? this skill level' + #13#10 +
    'isn''t even remotely fair.';

  SWSTRING: string =
    'this is the shareware version of doom.' + #13#10 +
    'you need to order the entire trilogy.';

  MSGOFF: string =
    'Messages OFF';
  MSGON: string =
    'Messages ON';

  NETEND: string =
    'you can''t end a netgame!' + #13#10;
  SENDGAME: string =
    'are you sure you want to end the game?' + #13#10;

  DOSY: string =
    '(press y to quit)';

var
  DETAILULTRA: string = 'Ultra detail';
  DETAILHI: string = 'High detail';
  DETAILNORM: string = 'Normal detail';
  DETAILMED: string = 'Medium detail';
  DETAILLOW: string = 'Low detail';
  DETAILLOWEST: string = 'Lowest detail';
  GAMMALVL0: string = 'Gamma correction OFF';
  GAMMALVL1: string = 'Gamma correction level 1';
  GAMMALVL2: string = 'Gamma correction level 2';
  GAMMALVL3: string = 'Gamma correction level 3';
  GAMMALVL4: string = 'Gamma correction level 4';
  EMPTYSTRING: string = 'empty slot';

//
//  P_inter.C
//
var
  GOTARMOR: string = 'Picked up the armor.';
  GOTMEGA: string = 'Picked up the MegaArmor!';
  GOTHTHBONUS: string = 'Picked up a health bonus.';
  GOTARMBONUS: string = 'Picked up an armor bonus.';
  GOTSTIM: string = 'Picked up a stimpack.';
  GOTMEDINEED: string = 'Picked up a medikit that you REALLY need!';
  GOTMEDIKIT: string = 'Picked up a medikit.';
  GOTSUPER: string = 'Supercharge!';

  GOTBLUECARD: string = 'Picked up a blue keycard.';
  GOTYELWCARD: string = 'Picked up a yellow keycard.';
  GOTREDCARD: string = 'Picked up a red keycard.';
  GOTBLUESKUL: string = 'Picked up a blue skull key.';
  GOTYELWSKUL: string = 'Picked up a yellow skull key.';
  GOTREDSKULL: string = 'Picked up a red skull key.';

  GOTINVUL: string = 'Invulnerability!';
  GOTBERSERK: string = 'Berserk!';
  GOTINVIS: string = 'Partial Invisibility';
  GOTSUIT: string = 'Radiation Shielding Suit';
  GOTMAP: string = 'Computer Area Map';
  GOTVISOR: string = 'Light Amplification Visor';
  GOTMSPHERE: string = 'MegaSphere!';

  GOTCLIP: string = 'Picked up a clip.';
  GOTCLIPBOX: string = 'Picked up a box of bullets.';
  GOTROCKET: string = 'Picked up a rocket.';
  GOTROCKBOX: string = 'Picked up a box of rockets.';
  GOTCELL: string = 'Picked up an energy cell.';
  GOTCELLBOX: string = 'Picked up an energy cell pack.';
  GOTSHELLS: string = 'Picked up 4 shotgun shells.';
// JVAL: 7/12/2007 Correctly display the amound of picked-up shells
  GOTONESHELL: string = 'Picked up a shotgun shell.';
  GOTMANYSHELLS: string = 'Picked up %d shotgun shells.';

  GOTSHELLBOX: string = 'Picked up a box of shotgun shells.';
  GOTBACKPACK: string = 'Picked up a backpack full of ammo!';

  GOTBFG9000: string = 'You got the BFG9000!  Oh, yes.';
  GOTCHAINGUN: string = 'You got the chaingun!';
  GOTCHAINSAW: string = 'A chainsaw!  Find some meat!';
  GOTLAUNCHER: string = 'You got the rocket launcher!';
  GOTPLASMA: string = 'You got the plasma gun!';
  GOTSHOTGUN: string = 'You got the shotgun!';
  GOTSHOTGUN2: string = 'You got the super shotgun!';

  MSGSECRETSECTOR: string = 'You found a secret area.';

//
// P_Doors.C
//
var
  PD_BLUEO: string = 'You need a blue key to activate this object';
  PD_REDO: string = 'You need a red key to activate this object';
  PD_YELLOWO: string = 'You need a yellow key to activate this object';
  PD_BLUEK: string = 'You need a blue key to open this door';
  PD_REDK: string = 'You need a red key to open this door';
  PD_YELLOWK: string = 'You need a yellow key to open this door';
//jff 02/05/98 Create messages specific to card and skull keys
  PD_BLUEC: string = 'You need a blue card to open this door';
  PD_REDC: string = 'You need a red card to open this door';
  PD_YELLOWC: string = 'You need a yellow card to open this door';
  PD_BLUES: string = 'You need a blue skull to open this door';
  PD_REDS: string = 'You need a red skull to open this door';
  PD_YELLOWS: string = 'You need a yellow skull to open this door';
  PD_ANY: string = 'Any key will open this door';
  PD_ALL3: string = 'You need all three keys to open this door';
  PD_ALL6: string = 'You need all six keys to open this door';

//
// G_game.C
//
var
  GGSAVED: string = 'game saved.';
var
  HUSTR_TALKTOSELF1: string = 'You mumble to yourself';
  HUSTR_TALKTOSELF2: string = 'Who''s there?';
  HUSTR_TALKTOSELF3: string = 'You scare yourself';
  HUSTR_TALKTOSELF4: string = 'You start to rave';
  HUSTR_TALKTOSELF5: string = 'You''ve lost it...';

  HUSTR_MESSAGESENT: string = '[Message Sent]';
  HUSTR_MSGU: string = '[Message unsent]';

  { The following should NOT be changed unless it seems }
  { just AWFULLY necessary }
  HUSTR_PLRGREEN: string = 'Green:';
  HUSTR_PLRINDIGO: string = 'Indigo:';
  HUSTR_PLRBROWN: string = 'Brown:';
  HUSTR_PLRRED: string = 'Red:';

  HUSTR_KEYGREEN: string = 'g';
  HUSTR_KEYINDIGO: string = 'i';
  HUSTR_KEYBROWN: string = 'b';
  HUSTR_KEYRED: string = 'r';

//
//  AM_map.C
//
  AMSTR_FOLLOWON: string = 'Follow Mode ON';
  AMSTR_FOLLOWOFF: string = 'Follow Mode OFF';
  AMSTR_GRIDON: string = 'Grid ON';
  AMSTR_GRIDOFF: string = 'Grid OFF';
  AMSTR_ROTATEON: string = 'Rotate ON';
  AMSTR_ROTATEOFF: string = 'Rotate OFF';
  AMSTR_MARKEDSPOT: string = 'Marked Spot';
  AMSTR_MARKSCLEARED: string = 'All Marks Cleared';

//
//  ST_stuff.C
//
  STSTR_MUS: string = 'Music Change';
  STSTR_NOMUS: string = 'IMPOSSIBLE SELECTION';
  STSTR_DQDON: string = 'Degreelessness Mode On';
  STSTR_DQDOFF: string = 'Degreelessness Mode Off';
  STSTR_LGON: string = 'Low Gravity Mode On';
  STSTR_LGOFF: string = 'Low Gravity Mode Off';

  STSTR_KEYSADDED: string = 'Keys Added';
  STSTR_KFAADDED: string = 'Very Happy Ammo Added';
  STSTR_FAADDED: string = 'Ammo (no keys) Added';

  STSTR_NCON: string = 'No Clipping Mode ON';
  STSTR_NCOFF: string = 'No Clipping Mode OFF';

  STSTR_BEHOLD: string = 'inVuln, Str, Inviso, Rad, Allmap, or Lite-amp';
  STSTR_BEHOLDX: string = 'Power-up Toggled';

  STSTR_CHOPPERS: string = '... doesn''t suck - GM';
  STSTR_CLEV: string = 'Changing Level...';

  STSTR_WLEV: string = 'Level specified not found';

  STSTR_MASSACRE: string = 'Massacre';

//
// F_Finale.C
//
  E1TEXT: string =
    'Once you beat the big badasses and' + #13#10 +
    'clean out the moon base you''re supposed' + #13#10 +
    'to win, aren''t you? Aren''t you? Where''s' + #13#10 +
    'your fat reward and ticket home? What' + #13#10 +
    'the hell is this? It''s not supposed to' + #13#10 +
    'end this way!' + #13#10 +
    ' ' + #13#10 +
    'It stinks like rotten meat, but looks' + #13#10 +
    'like the lost Deimos base.  Looks like' + #13#10 +
    'you''re stuck on The Shores of Hell.' + #13#10 +
    'The only way out is through.' + #13#10 +
    ' ' + #13#10 +
    'To continue the DOOM experience, play' + #13#10 +
    'The Shores of Hell and its amazing' + #13#10 +
    'sequel, Inferno!' + #13#10;

  E2TEXT: string =
    'You''ve done it! The hideous cyber-' + #13#10 +
    'demon lord that ruled the lost Deimos' + #13#10 +
    'moon base has been slain and you' + #13#10 +
    'are triumphant! But ... where are' + #13#10 +
    'you? You clamber to the edge of the' + #13#10 +
    'moon and look down to see the awful' + #13#10 +
    'truth.' + #13#10 +
    ' ' + #13#10 +
    'Deimos floats above Hell itself!' + #13#10 +
    'You''ve never heard of anyone escaping' + #13#10 +
    'from Hell, but you''ll make the bastards' + #13#10 +
    'sorry they ever heard of you! Quickly,' + #13#10 +
    'you rappel down to  the surface of' + #13#10 +
    'Hell.' + #13#10 +
    ' ' + #13#10 +
    'Now, it''s on to the final chapter of' + #13#10 +
    'DOOM! -- Inferno.';

  E3TEXT: string =
    'The loathsome spiderdemon that' + #13#10 +
    'masterminded the invasion of the moon' + #13#10 +
    'bases and caused so much death has had' + #13#10 +
    'its ass kicked for all time.' + #13#10 +
    '' + #13#10 +
    'A hidden doorway opens and you enter.' + #13#10 +
    'You''ve proven too tough for Hell to' + #13#10 +
    'contain, and now Hell at last plays' + #13#10 +
    'fair -- for you emerge from the door' + #13#10 +
    'to see the green fields of Earth!' + #13#10 +
    'Home at last.' + #13#10 +
    ' ' + #13#10 +
    'You wonder what''s been happening on' + #13#10 +
    'Earth while you were battling evil' + #13#10 +
    'unleashed. It''s good that no Hell-' + #13#10 +
    'spawn could have come through that' + #13#10 +
    'door with you ...';

  E4TEXT: string =
    'the spider mastermind must have sent forth' + #13#10 +
    'its legions of hellspawn before your' + #13#10 +
    'final confrontation with that terrible' + #13#10 +
    'beast from hell.  but you stepped forward' + #13#10 +
    'and brought forth eternal damnation and' + #13#10 +
    'suffering upon the horde as a true hero' + #13#10 +
    'would in the face of something so evil.' + #13#10 +
    ' ' + #13#10 +
    'besides, someone was gonna pay for what' + #13#10 +
    'happened to daisy, your pet rabbit.' + #13#10 +
    ' ' + #13#10 +
    'but now, you see spread before you more' + #13#10 +
    'potential pain and gibbitude as a nation' + #13#10 +
    'of demons run amok among our cities.' + #13#10 +
    ' ' + #13#10 +
    'next stop, hell on earth!';

// after level 6, put this:

  C1TEXT: string =
    'YOU HAVE ENTERED DEEPLY INTO THE INFESTED' + #13#10 +
    'STARPORT. BUT SOMETHING IS WRONG. THE' + #13#10 +
    'MONSTERS HAVE BROUGHT THEIR OWN REALITY' + #13#10 +
    'WITH THEM, AND THE STARPORT''S TECHNOLOGY' + #13#10 +
    'IS BEING SUBVERTED BY THEIR PRESENCE.' + #13#10 +
    ' ' + #13#10 +
    'AHEAD, YOU SEE AN OUTPOST OF HELL, A' + #13#10 +
    'FORTIFIED ZONE. IF YOU CAN GET PAST IT,' + #13#10 +
    'YOU CAN PENETRATE INTO THE HAUNTED HEART' + #13#10 +
    'OF THE STARBASE AND FIND THE CONTROLLING' + #13#10 +
    'SWITCH WHICH HOLDS EARTH''S POPULATION' + #13#10 +
    'HOSTAGE.';

// After level 11, put this:

  C2TEXT: string =
    'YOU HAVE WON! YOUR VICTORY HAS ENABLED' + #13#10 +
    'HUMANKIND TO EVACUATE EARTH AND ESCAPE' + #13#10 +
    'THE NIGHTMARE.  NOW YOU ARE THE ONLY' + #13#10 +
    'HUMAN LEFT ON THE FACE OF THE PLANET.' + #13#10 +
    'CANNIBAL MUTATIONS, CARNIVOROUS ALIENS,' + #13#10 +
    'AND EVIL SPIRITS ARE YOUR ONLY NEIGHBORS.' + #13#10 +
    'YOU SIT BACK AND WAIT FOR DEATH, CONTENT' + #13#10 +
    'THAT YOU HAVE SAVED YOUR SPECIES.' + #13#10 +
    ' ' + #13#10 +
    'BUT THEN, EARTH CONTROL BEAMS DOWN A' + #13#10 +
    'MESSAGE FROM SPACE: ''SENSORS HAVE LOCATED' + #13#10 +
    'THE SOURCE OF THE ALIEN INVASION. IF YOU' + #13#10 +
    'GO THERE, YOU MAY BE ABLE TO BLOCK THEIR' + #13#10 +
    'ENTRY.  THE ALIEN BASE IS IN THE HEART OF' + #13#10 +
    'YOUR OWN HOME CITY, NOT FAR FROM THE' + #13#10 +
    'STARPORT.'' SLOWLY AND PAINFULLY YOU GET' + #13#10 +
    'UP AND RETURN TO THE FRAY.';

// After level 20, put this:

  C3TEXT: string =
    'YOU ARE AT THE CORRUPT HEART OF THE CITY,' + #13#10 +
    'SURROUNDED BY THE CORPSES OF YOUR ENEMIES.' + #13#10 +
    'YOU SEE NO WAY TO DESTROY THE CREATURES' + #13#10 +
    'ENTRYWAY ON THIS SIDE, SO YOU CLENCH YOUR' + #13#10 +
    'TEETH AND PLUNGE THROUGH IT.' + #13#10 +
    ' ' + #13#10 +
    'THERE MUST BE A WAY TO CLOSE IT ON THE' + #13#10 +
    'OTHER SIDE. WHAT DO YOU CARE IF YOU''VE' + #13#10 +
    'GOT TO GO THROUGH HELL TO GET TO IT?';

// After level 29, put this:

  C4TEXT: string =
    'THE HORRENDOUS VISAGE OF THE BIGGEST' + #13#10 +
    'DEMON YOU''VE EVER SEEN CRUMBLES BEFORE' + #13#10 +
    'YOU, AFTER YOU PUMP YOUR ROCKETS INTO' + #13#10 +
    'HIS EXPOSED BRAIN. THE MONSTER SHRIVELS' + #13#10 +
    'UP AND DIES, ITS THRASHING LIMBS' + #13#10 +
    'DEVASTATING UNTOLD MILES OF HELL''S' + #13#10 +
    'SURFACE.' + #13#10 +
    ' ' + #13#10 +
    'YOU''VE DONE IT. THE INVASION IS OVER.' + #13#10 +
    'EARTH IS SAVED. HELL IS A WRECK. YOU' + #13#10 +
    'WONDER WHERE BAD FOLKS WILL GO WHEN THEY' + #13#10 +
    'DIE, NOW. WIPING THE SWEAT FROM YOUR' + #13#10 +
    'FOREHEAD YOU BEGIN THE LONG TREK BACK' + #13#10 +
    'HOME. REBUILDING EARTH OUGHT TO BE A' + #13#10 +
    'LOT MORE FUN THAN RUINING IT WAS.' + #13#10;

// Before level 31, put this:

  C5TEXT: string =
    'CONGRATULATIONS, YOU''VE FOUND THE SECRET' + #13#10 +
    'LEVEL! LOOKS LIKE IT''S BEEN BUILT BY' + #13#10 +
    'HUMANS, RATHER THAN DEMONS. YOU WONDER' + #13#10 +
    'WHO THE INMATES OF THIS CORNER OF HELL' + #13#10 +
    'WILL BE.';

// Before level 32, put this:

  C6TEXT: string =
    'CONGRATULATIONS, YOU''VE FOUND THE' + #13#10 +
    'SUPER SECRET LEVEL!  YOU''D BETTER' + #13#10 +
    'BLAZE THROUGH THIS ONE!' + #13#10;

// after map 06

  P1TEXT: string =
    'You gloat over the steaming carcass of the' + #13#10 +
    'Guardian.  With its death, you''ve wrested' + #13#10 +
    'the Accelerator from the stinking claws' + #13#10 +
    'of Hell.  You relax and glance around the' + #13#10 +
    'room.  Damn!  There was supposed to be at' + #13#10 +
    'least one working prototype, but you can''t' + #13#10 +
    'see it. The demons must have taken it.' + #13#10 +
    ' ' + #13#10 +
    'You must find the prototype, or all your' + #13#10 +
    'struggles will have been wasted. Keep' + #13#10 +
    'moving, keep fighting, keep killing.' + #13#10 +
    'Oh yes, keep living, too.';

// after map 11

  P2TEXT: string =
    'Even the deadly Arch-Vile labyrinth could' + #13#10 +
    'not stop you, and you''ve gotten to the' + #13#10 +
    'prototype Accelerator which is soon' + #13#10 +
    'efficiently and permanently deactivated.' + #13#10 +
    ' ' + #13#10 +
    'You''re good at that kind of thing.';

// after map 20

  P3TEXT: string =
    'You''ve bashed and battered your way into' + #13#10 +
    'the heart of the devil-hive.  Time for a' + #13#10 +
    'Search-and-Destroy mission, aimed at the' + #13#10 +
    'Gatekeeper, whose foul offspring is' + #13#10 +
    'cascading to Earth.  Yeah, he''s bad. But' + #13#10 +
    'you know who''s worse!' + #13#10 +
    ' ' + #13#10 +
    'Grinning evilly, you check your gear, and' + #13#10 +
    'get ready to give the bastard a little Hell' + #13#10 +
    'of your own making!';

// after map 30

  P4TEXT: string =
    'The Gatekeeper''s evil face is splattered' + #13#10 +
    'all over the place.  As its tattered corpse' + #13#10 +
    'collapses, an inverted Gate forms and' + #13#10 +
    'sucks down the shards of the last' + #13#10 +
    'prototype Accelerator, not to mention the' + #13#10 +
    'few remaining demons.  You''re done. Hell' + #13#10 +
    'has gone back to pounding bad dead folks ' + #13#10 +
    'instead of good live ones.  Remember to' + #13#10 +
    'tell your grandkids to put a rocket' + #13#10 +
    'launcher in your coffin. If you go to Hell' + #13#10 +
    'when you die, you''ll need it for some' + #13#10 +
    'final cleaning-up ...';

// before map 31

  P5TEXT: string =
    'You''ve found the second-hardest level we' + #13#10 +
    'got. Hope you have a saved game a level or' + #13#10 +
    'two previous.  If not, be prepared to die' + #13#10 +
    'aplenty. For master marines only.';

// before map 32

  P6TEXT: string =
    'Betcha wondered just what WAS the hardest' + #13#10 +
    'level we had ready for ya?  Now you know.' + #13#10 +
    'No one gets out alive.';

  T1TEXT: string =
    'You''ve fought your way out of the infested' + #13#10 +
    'experimental labs.   It seems that UAC has' + #13#10 +
    'once again gulped it down.  With their' + #13#10 +
    'high turnover, it must be hard for poor' + #13#10 +
    'old UAC to buy corporate health insurance' + #13#10 +
    'nowadays..' + #13#10 +
    ' ' + #13#10 +
    'Ahead lies the military complex, now' + #13#10 +
    'swarming with diseased horrors hot to get' + #13#10 +
    'their teeth into you. With luck, the' + #13#10 +
    'complex still has some warlike ordnance' + #13#10 +
    'laying around.';

  T2TEXT: string =
    'You hear the grinding of heavy machinery' + #13#10 +
    'ahead.  You sure hope they''re not stamping' + #13#10 +
    'out new hellspawn, but you''re ready to' + #13#10 +
    'ream out a whole herd if you have to.' + #13#10 +
    'They might be planning a blood feast, but' + #13#10 +
    'you feel about as mean as two thousand' + #13#10 +
    'maniacs packed into one mad killer.' + #13#10 +
    ' ' + #13#10 +
    'You don''t plan to go down easy.';

  T3TEXT: string =
    'The vista opening ahead looks real damn' + #13#10 +
    'familiar. Smells familiar, too -- like' + #13#10 +
    'fried excrement. You didn''t like this' + #13#10 +
    'place before, and you sure as hell ain''t' + #13#10 +
    'planning to like it now. The more you' + #13#10 +
    'brood on it, the madder you get.' + #13#10 +
    'Hefting your gun, an evil grin trickles' + #13#10 +
    'onto your face. Time to take some names.';

  T4TEXT: string =
    'Suddenly, all is silent, from one horizon' + #13#10 +
    'to the other. The agonizing echo of Hell' + #13#10 +
    'fades away, the nightmare sky turns to' + #13#10 +
    'blue, the heaps of monster corpses start ' + #13#10 +
    'to evaporate along with the evil stench ' + #13#10 +
    'that filled the air. Jeeze, maybe you''ve' + #13#10 +
    'done it. Have you really won?' + #13#10 +
    ' ' + #13#10 +
    'Something rumbles in the distance.' + #13#10 +
    'A blue light begins to glow inside the' + #13#10 +
    'ruined skull of the demon-spitter.';

  T5TEXT: string =
    'What now? Looks totally different. Kind' + #13#10 +
    'of like King Tut''s condo. Well,' + #13#10 +
    'whatever''s here can''t be any worse' + #13#10 +
    'than usual. Can it?  Or maybe it''s best' + #13#10 +
    'to let sleeping gods lie..';

  T6TEXT: string =
    'Time for a vacation. You''ve burst the' + #13#10 +
    'bowels of hell and by golly you''re ready' + #13#10 +
    'for a break. You mutter to yourself,' + #13#10 +
    'Maybe someone else can kick Hell''s ass' + #13#10 +
    'next time around. Ahead lies a quiet town,' + #13#10 +
    'with peaceful flowing water, quaint' + #13#10 +
    'buildings, and presumably no Hellspawn.' + #13#10 +
    ' ' + #13#10 +
    'As you step off the transport, you hear' + #13#10 +
    'the stomp of a cyberdemon''s iron shoe.';
var
  MSG_MODIFIEDGAME: string =
      '===========================================================================' + #13#10 +
      'ATTENTION:  This version of DOOM has been modified.  If you would like to' + #13#10 +
      'get a copy of the original game, call 1-800-IDGAMES or see the readme file.' + #13#10 +
      '        You will not receive technical support for modified games.' + #13#10 +
      '                      press enter to continue' + #13#10 +
      '===========================================================================' + #13#10;

  MSG_SHAREWARE: string =
        '===========================================================================' + #13#10 +
        '                                Shareware!' + #13#10 +
        '===========================================================================' + #13#10;

  MSG_COMMERCIAL: string =
        '===========================================================================' + #13#10 +
        '                 Commercial product - do not distribute!' + #13#10 +
        '         Please report software piracy to the SPA: 1-800-388-PIR8' + #13#10 +
        '===========================================================================' + #13#10;

  MSG_UNDETERMINED: string =
        '===========================================================================' + #13#10 +
        '                       Undetermined version! (Ouch)' + #13#10 +
        '===========================================================================' + #13#10;

const
  CVariables: array[0..152] of TLegacyDoomTexts.TVariable = (
    (Name: 'D_DEVSTR'; Text: @D_DEVSTR),
    (Name: 'D_CDROM'; Text: @D_CDROM),
    (Name: 'PRESSKEY'; Text: @PRESSKEY),
    (Name: 'PRESSYN'; Text: @PRESSYN),
    (Name: 'QUITMSG'; Text: @QUITMSG),
    (Name: 'LOADNET'; Text: @LOADNET),
    (Name: 'QLOADNET'; Text: @QLOADNET),
    (Name: 'QSAVESPOT'; Text: @QSAVESPOT),
    (Name: 'SAVEDEAD'; Text: @SAVEDEAD),
    (Name: 'QSPROMPT'; Text: @QSPROMPT),
    (Name: 'QLPROMPT'; Text: @QLPROMPT),
    (Name: 'SNEWGAME'; Text: @SNEWGAME),
    (Name: 'SNIGHTMARE'; Text: @SNIGHTMARE),
    (Name: 'SWSTRING'; Text: @SWSTRING),
    (Name: 'MSGOFF'; Text: @MSGOFF),
    (Name: 'MSGON'; Text: @MSGON),
    (Name: 'NETEND'; Text: @NETEND),
    (Name: 'SENDGAME'; Text: @SENDGAME),
    (Name: 'DOSY'; Text: @DOSY),
    (Name: 'DETAILULTRA'; Text: @DETAILULTRA),
    (Name: 'DETAILHI'; Text: @DETAILHI),
    (Name: 'DETAILNORM'; Text: @DETAILNORM),
    (Name: 'DETAILMED'; Text: @DETAILMED),
    (Name: 'DETAILLOW'; Text: @DETAILLOW),
    (Name: 'DETAILLOWEST'; Text: @DETAILLOWEST),
    (Name: 'GAMMALVL0'; Text: @GAMMALVL0),
    (Name: 'GAMMALVL1'; Text: @GAMMALVL1),
    (Name: 'GAMMALVL2'; Text: @GAMMALVL2),
    (Name: 'GAMMALVL3'; Text: @GAMMALVL3),
    (Name: 'GAMMALVL4'; Text: @GAMMALVL4),
    (Name: 'EMPTYSTRING'; Text: @EMPTYSTRING),
    (Name: 'GOTARMOR'; Text: @GOTARMOR),
    (Name: 'GOTMEGA'; Text: @GOTMEGA),
    (Name: 'GOTHTHBONUS'; Text: @GOTHTHBONUS),
    (Name: 'GOTARMBONUS'; Text: @GOTARMBONUS),
    (Name: 'GOTSTIM'; Text: @GOTSTIM),
    (Name: 'GOTMEDINEED'; Text: @GOTMEDINEED),
    (Name: 'GOTMEDIKIT'; Text: @GOTMEDIKIT),
    (Name: 'GOTSUPER'; Text: @GOTSUPER),
    (Name: 'GOTBLUECARD'; Text: @GOTBLUECARD),
    (Name: 'GOTYELWCARD'; Text: @GOTYELWCARD),
    (Name: 'GOTREDCARD'; Text: @GOTREDCARD),
    (Name: 'GOTBLUESKUL'; Text: @GOTBLUESKUL),
    (Name: 'GOTYELWSKUL'; Text: @GOTYELWSKUL),
    (Name: 'GOTREDSKULL'; Text: @GOTREDSKULL),
    (Name: 'GOTINVUL'; Text: @GOTINVUL),
    (Name: 'GOTBERSERK'; Text: @GOTBERSERK),
    (Name: 'GOTINVIS'; Text: @GOTINVIS),
    (Name: 'GOTSUIT'; Text: @GOTSUIT),
    (Name: 'GOTMAP'; Text: @GOTMAP),
    (Name: 'GOTVISOR'; Text: @GOTVISOR),
    (Name: 'GOTMSPHERE'; Text: @GOTMSPHERE),
    (Name: 'GOTCLIP'; Text: @GOTCLIP),
    (Name: 'GOTCLIPBOX'; Text: @GOTCLIPBOX),
    (Name: 'GOTROCKET'; Text: @GOTROCKET),
    (Name: 'GOTROCKBOX'; Text: @GOTROCKBOX),
    (Name: 'GOTCELL'; Text: @GOTCELL),
    (Name: 'GOTCELLBOX'; Text: @GOTCELLBOX),
    (Name: 'GOTSHELLS'; Text: @GOTSHELLS),
    (Name: 'GOTONESHELL'; Text: @GOTONESHELL),
    (Name: 'GOTMANYSHELLS'; Text: @GOTMANYSHELLS),
    (Name: 'GOTSHELLBOX'; Text: @GOTSHELLBOX),
    (Name: 'GOTBACKPACK'; Text: @GOTBACKPACK),
    (Name: 'GOTBFG9000'; Text: @GOTBFG9000),
    (Name: 'GOTCHAINGUN'; Text: @GOTCHAINGUN),
    (Name: 'GOTCHAINSAW'; Text: @GOTCHAINSAW),
    (Name: 'GOTLAUNCHER'; Text: @GOTLAUNCHER),
    (Name: 'GOTPLASMA'; Text: @GOTPLASMA),
    (Name: 'GOTSHOTGUN'; Text: @GOTSHOTGUN),
    (Name: 'GOTSHOTGUN2'; Text: @GOTSHOTGUN2),
    (Name: 'MSGSECRETSECTOR'; Text: @MSGSECRETSECTOR),
    (Name: 'PD_BLUEO'; Text: @PD_BLUEO),
    (Name: 'PD_REDO'; Text: @PD_REDO),
    (Name: 'PD_YELLOWO'; Text: @PD_YELLOWO),
    (Name: 'PD_BLUEK'; Text: @PD_BLUEK),
    (Name: 'PD_REDK'; Text: @PD_REDK),
    (Name: 'PD_YELLOWK'; Text: @PD_YELLOWK),
    (Name: 'PD_BLUEC'; Text: @PD_BLUEC),
    (Name: 'PD_REDC'; Text: @PD_REDC),
    (Name: 'PD_YELLOWC'; Text: @PD_YELLOWC),
    (Name: 'PD_BLUES'; Text: @PD_BLUES),
    (Name: 'PD_REDS'; Text: @PD_REDS),
    (Name: 'PD_YELLOWS'; Text: @PD_YELLOWS),
    (Name: 'PD_ANY'; Text: @PD_ANY),
    (Name: 'PD_ALL3'; Text: @PD_ALL3),
    (Name: 'PD_ALL6'; Text: @PD_ALL6),
    (Name: 'GGSAVED'; Text: @GGSAVED),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @HUSTR_TALKTOSELF1),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @HUSTR_TALKTOSELF2),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @HUSTR_TALKTOSELF3),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @HUSTR_TALKTOSELF4),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @HUSTR_TALKTOSELF5),
    (Name: 'HUSTR_MESSAGESENT'; Text: @HUSTR_MESSAGESENT),
    (Name: 'HUSTR_MSGU'; Text: @HUSTR_MSGU),
    (Name: 'HUSTR_PLRGREEN'; Text: @HUSTR_PLRGREEN),
    (Name: 'HUSTR_PLRINDIGO'; Text: @HUSTR_PLRINDIGO),
    (Name: 'HUSTR_PLRBROWN'; Text: @HUSTR_PLRBROWN),
    (Name: 'HUSTR_PLRRED'; Text: @HUSTR_PLRRED),
    (Name: 'HUSTR_KEYGREEN'; Text: @HUSTR_KEYGREEN),
    (Name: 'HUSTR_KEYINDIGO'; Text: @HUSTR_KEYINDIGO),
    (Name: 'HUSTR_KEYBROWN'; Text: @HUSTR_KEYBROWN),
    (Name: 'HUSTR_KEYRED'; Text: @HUSTR_KEYRED),
    (Name: 'AMSTR_FOLLOWON'; Text: @AMSTR_FOLLOWON),
    (Name: 'AMSTR_FOLLOWOFF'; Text: @AMSTR_FOLLOWOFF),
    (Name: 'AMSTR_GRIDON'; Text: @AMSTR_GRIDON),
    (Name: 'AMSTR_GRIDOFF'; Text: @AMSTR_GRIDOFF),
    (Name: 'AMSTR_ROTATEON'; Text: @AMSTR_ROTATEON),
    (Name: 'AMSTR_ROTATEOFF'; Text: @AMSTR_ROTATEOFF),
    (Name: 'AMSTR_MARKEDSPOT'; Text: @AMSTR_MARKEDSPOT),
    (Name: 'AMSTR_MARKSCLEARED'; Text: @AMSTR_MARKSCLEARED),
    (Name: 'STSTR_MUS'; Text: @STSTR_MUS),
    (Name: 'STSTR_NOMUS'; Text: @STSTR_NOMUS),
    (Name: 'STSTR_DQDON'; Text: @STSTR_DQDON),
    (Name: 'STSTR_DQDOFF'; Text: @STSTR_DQDOFF),
    (Name: 'STSTR_LGON'; Text: @STSTR_LGON),
    (Name: 'STSTR_LGOFF'; Text: @STSTR_LGOFF),
    (Name: 'STSTR_KEYSADDED'; Text: @STSTR_KEYSADDED),
    (Name: 'STSTR_KFAADDED'; Text: @STSTR_KFAADDED),
    (Name: 'STSTR_FAADDED'; Text: @STSTR_FAADDED),
    (Name: 'STSTR_NCON'; Text: @STSTR_NCON),
    (Name: 'STSTR_NCOFF'; Text: @STSTR_NCOFF),
    (Name: 'STSTR_BEHOLD'; Text: @STSTR_BEHOLD),
    (Name: 'STSTR_BEHOLDX'; Text: @STSTR_BEHOLDX),
    (Name: 'STSTR_CHOPPERS'; Text: @STSTR_CHOPPERS),
    (Name: 'STSTR_CLEV'; Text: @STSTR_CLEV),
    (Name: 'STSTR_WLEV'; Text: @STSTR_WLEV),
    (Name: 'STSTR_MASSACRE'; Text: @STSTR_MASSACRE),
    (Name: 'E1TEXT'; Text: @E1TEXT),
    (Name: 'E2TEXT'; Text: @E2TEXT),
    (Name: 'E3TEXT'; Text: @E3TEXT),
    (Name: 'E4TEXT'; Text: @E4TEXT),
    (Name: 'C1TEXT'; Text: @C1TEXT),
    (Name: 'C2TEXT'; Text: @C2TEXT),
    (Name: 'C3TEXT'; Text: @C3TEXT),
    (Name: 'C4TEXT'; Text: @C4TEXT),
    (Name: 'C5TEXT'; Text: @C5TEXT),
    (Name: 'C6TEXT'; Text: @C6TEXT),
    (Name: 'P1TEXT'; Text: @P1TEXT),
    (Name: 'P2TEXT'; Text: @P2TEXT),
    (Name: 'P3TEXT'; Text: @P3TEXT),
    (Name: 'P4TEXT'; Text: @P4TEXT),
    (Name: 'P5TEXT'; Text: @P5TEXT),
    (Name: 'P6TEXT'; Text: @P6TEXT),
    (Name: 'T1TEXT'; Text: @T1TEXT),
    (Name: 'T2TEXT'; Text: @T2TEXT),
    (Name: 'T3TEXT'; Text: @T3TEXT),
    (Name: 'T4TEXT'; Text: @T4TEXT),
    (Name: 'T5TEXT'; Text: @T5TEXT),
    (Name: 'T6TEXT'; Text: @T6TEXT),
    (Name: 'MSG_MODIFIEDGAME'; Text: @MSG_MODIFIEDGAME),
    (Name: 'MSG_SHAREWARE'; Text: @MSG_SHAREWARE),
    (Name: 'MSG_COMMERCIAL'; Text: @MSG_COMMERCIAL),
    (Name: 'MSG_UNDETERMINED'; Text: @MSG_UNDETERMINED));

// The DEH_AddString calls of the old deh_main that pointed to a variable of d_englsh (base 18543b073)
const
  CEntries: array[0..151] of TLegacyDoomTexts.TEntry = (
    (Name: 'QUITMSG'; Text: @QUITMSG; Run: 0),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @HUSTR_TALKTOSELF1; Run: 1),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @HUSTR_TALKTOSELF2; Run: 1),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @HUSTR_TALKTOSELF3; Run: 1),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @HUSTR_TALKTOSELF4; Run: 1),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @HUSTR_TALKTOSELF5; Run: 1),
    (Name: 'HUSTR_MESSAGESENT'; Text: @HUSTR_MESSAGESENT; Run: 1),
    (Name: 'HUSTR_MSGU'; Text: @HUSTR_MSGU; Run: 1),
    (Name: 'HUSTR_PLRGREEN'; Text: @HUSTR_PLRGREEN; Run: 1),
    (Name: 'HUSTR_PLRINDIGO'; Text: @HUSTR_PLRINDIGO; Run: 1),
    (Name: 'HUSTR_PLRBROWN'; Text: @HUSTR_PLRBROWN; Run: 1),
    (Name: 'HUSTR_PLRRED'; Text: @HUSTR_PLRRED; Run: 1),
    (Name: 'AMSTR_FOLLOWON'; Text: @AMSTR_FOLLOWON; Run: 2),
    (Name: 'AMSTR_FOLLOWOFF'; Text: @AMSTR_FOLLOWOFF; Run: 2),
    (Name: 'AMSTR_GRIDON'; Text: @AMSTR_GRIDON; Run: 2),
    (Name: 'AMSTR_GRIDOFF'; Text: @AMSTR_GRIDOFF; Run: 2),
    (Name: 'AMSTR_ROTATEON'; Text: @AMSTR_ROTATEON; Run: 2),
    (Name: 'AMSTR_ROTATEOFF'; Text: @AMSTR_ROTATEOFF; Run: 2),
    (Name: 'AMSTR_MARKEDSPOT'; Text: @AMSTR_MARKEDSPOT; Run: 2),
    (Name: 'AMSTR_MARKSCLEARED'; Text: @AMSTR_MARKSCLEARED; Run: 2),
    (Name: 'STSTR_MUS'; Text: @STSTR_MUS; Run: 2),
    (Name: 'STSTR_NOMUS'; Text: @STSTR_NOMUS; Run: 2),
    (Name: 'STSTR_DQDON'; Text: @STSTR_DQDON; Run: 2),
    (Name: 'STSTR_DQDOFF'; Text: @STSTR_DQDOFF; Run: 2),
    (Name: 'STSTR_KEYSADDED'; Text: @STSTR_KEYSADDED; Run: 2),
    (Name: 'STSTR_KFAADDED'; Text: @STSTR_KFAADDED; Run: 2),
    (Name: 'STSTR_FAADDED'; Text: @STSTR_FAADDED; Run: 2),
    (Name: 'STSTR_NCON'; Text: @STSTR_NCON; Run: 2),
    (Name: 'STSTR_NCOFF'; Text: @STSTR_NCOFF; Run: 2),
    (Name: 'STSTR_BEHOLD'; Text: @STSTR_BEHOLD; Run: 2),
    (Name: 'STSTR_BEHOLDX'; Text: @STSTR_BEHOLDX; Run: 2),
    (Name: 'STSTR_CHOPPERS'; Text: @STSTR_CHOPPERS; Run: 2),
    (Name: 'STSTR_CLEV'; Text: @STSTR_CLEV; Run: 2),
    (Name: 'STSTR_LGON'; Text: @STSTR_LGON; Run: 2),
    (Name: 'STSTR_LGOFF'; Text: @STSTR_LGOFF; Run: 2),
    (Name: 'STSTR_MASSACRE'; Text: @STSTR_MASSACRE; Run: 2),
    (Name: 'E1TEXT'; Text: @E1TEXT; Run: 2),
    (Name: 'E2TEXT'; Text: @E2TEXT; Run: 2),
    (Name: 'E3TEXT'; Text: @E3TEXT; Run: 2),
    (Name: 'E4TEXT'; Text: @E4TEXT; Run: 2),
    (Name: 'C1TEXT'; Text: @C1TEXT; Run: 2),
    (Name: 'C2TEXT'; Text: @C2TEXT; Run: 2),
    (Name: 'C3TEXT'; Text: @C3TEXT; Run: 2),
    (Name: 'C4TEXT'; Text: @C4TEXT; Run: 2),
    (Name: 'C5TEXT'; Text: @C5TEXT; Run: 2),
    (Name: 'C6TEXT'; Text: @C6TEXT; Run: 2),
    (Name: 'P1TEXT'; Text: @P1TEXT; Run: 2),
    (Name: 'P2TEXT'; Text: @P2TEXT; Run: 2),
    (Name: 'P3TEXT'; Text: @P3TEXT; Run: 2),
    (Name: 'P4TEXT'; Text: @P4TEXT; Run: 2),
    (Name: 'P5TEXT'; Text: @P5TEXT; Run: 2),
    (Name: 'P6TEXT'; Text: @P6TEXT; Run: 2),
    (Name: 'T1TEXT'; Text: @T1TEXT; Run: 2),
    (Name: 'T2TEXT'; Text: @T2TEXT; Run: 2),
    (Name: 'T3TEXT'; Text: @T3TEXT; Run: 2),
    (Name: 'T4TEXT'; Text: @T4TEXT; Run: 2),
    (Name: 'T5TEXT'; Text: @T5TEXT; Run: 2),
    (Name: 'T6TEXT'; Text: @T6TEXT; Run: 2),
    (Name: 'MSG_MODIFIEDGAME'; Text: @MSG_MODIFIEDGAME; Run: 2),
    (Name: 'MSG_SHAREWARE'; Text: @MSG_SHAREWARE; Run: 2),
    (Name: 'MSG_COMMERCIAL'; Text: @MSG_COMMERCIAL; Run: 2),
    (Name: 'MSG_UNDETERMINED'; Text: @MSG_UNDETERMINED; Run: 2),
    (Name: 'GOTARMOR'; Text: @GOTARMOR; Run: 2),
    (Name: 'GOTMEGA'; Text: @GOTMEGA; Run: 2),
    (Name: 'GOTHTHBONUS'; Text: @GOTHTHBONUS; Run: 2),
    (Name: 'GOTARMBONUS'; Text: @GOTARMBONUS; Run: 2),
    (Name: 'GOTSTIM'; Text: @GOTSTIM; Run: 2),
    (Name: 'GOTMEDINEED'; Text: @GOTMEDINEED; Run: 2),
    (Name: 'GOTMEDIKIT'; Text: @GOTMEDIKIT; Run: 2),
    (Name: 'GOTSUPER'; Text: @GOTSUPER; Run: 2),
    (Name: 'GOTBLUECARD'; Text: @GOTBLUECARD; Run: 2),
    (Name: 'GOTYELWCARD'; Text: @GOTYELWCARD; Run: 2),
    (Name: 'GOTREDCARD'; Text: @GOTREDCARD; Run: 2),
    (Name: 'GOTBLUESKUL'; Text: @GOTBLUESKUL; Run: 2),
    (Name: 'GOTYELWSKUL'; Text: @GOTYELWSKUL; Run: 2),
    (Name: 'GOTREDSKULL'; Text: @GOTREDSKULL; Run: 2),
    (Name: 'GOTINVUL'; Text: @GOTINVUL; Run: 2),
    (Name: 'GOTBERSERK'; Text: @GOTBERSERK; Run: 2),
    (Name: 'GOTINVIS'; Text: @GOTINVIS; Run: 2),
    (Name: 'GOTSUIT'; Text: @GOTSUIT; Run: 2),
    (Name: 'GOTMAP'; Text: @GOTMAP; Run: 2),
    (Name: 'GOTVISOR'; Text: @GOTVISOR; Run: 2),
    (Name: 'GOTMSPHERE'; Text: @GOTMSPHERE; Run: 2),
    (Name: 'GOTCLIP'; Text: @GOTCLIP; Run: 2),
    (Name: 'GOTCLIPBOX'; Text: @GOTCLIPBOX; Run: 2),
    (Name: 'GOTROCKET'; Text: @GOTROCKET; Run: 2),
    (Name: 'GOTROCKBOX'; Text: @GOTROCKBOX; Run: 2),
    (Name: 'GOTCELL'; Text: @GOTCELL; Run: 2),
    (Name: 'GOTCELLBOX'; Text: @GOTCELLBOX; Run: 2),
    (Name: 'GOTSHELLS'; Text: @GOTSHELLS; Run: 2),
    (Name: 'GOTONESHELL'; Text: @GOTONESHELL; Run: 2),
    (Name: 'GOTMANYSHELLS'; Text: @GOTMANYSHELLS; Run: 2),
    (Name: 'GOTSHELLBOX'; Text: @GOTSHELLBOX; Run: 2),
    (Name: 'GOTBACKPACK'; Text: @GOTBACKPACK; Run: 2),
    (Name: 'GOTBFG9000'; Text: @GOTBFG9000; Run: 2),
    (Name: 'GOTCHAINGUN'; Text: @GOTCHAINGUN; Run: 2),
    (Name: 'GOTCHAINSAW'; Text: @GOTCHAINSAW; Run: 2),
    (Name: 'GOTLAUNCHER'; Text: @GOTLAUNCHER; Run: 2),
    (Name: 'GOTPLASMA'; Text: @GOTPLASMA; Run: 2),
    (Name: 'GOTSHOTGUN'; Text: @GOTSHOTGUN; Run: 2),
    (Name: 'GOTSHOTGUN2'; Text: @GOTSHOTGUN2; Run: 2),
    (Name: 'MSGSECRETSECTOR'; Text: @MSGSECRETSECTOR; Run: 2),
    (Name: 'DETAILULTRA'; Text: @DETAILULTRA; Run: 2),
    (Name: 'DETAILHI'; Text: @DETAILHI; Run: 2),
    (Name: 'DETAILHIGH'; Text: @DETAILHI; Run: 2),
    (Name: 'DETAILNORM'; Text: @DETAILNORM; Run: 2),
    (Name: 'DETAILNORMAL'; Text: @DETAILNORM; Run: 2),
    (Name: 'DETAILMED'; Text: @DETAILMED; Run: 2),
    (Name: 'DETAILMEDIUM'; Text: @DETAILMED; Run: 2),
    (Name: 'DETAILLO'; Text: @DETAILLOW; Run: 2),
    (Name: 'DETAILLOW'; Text: @DETAILLOW; Run: 2),
    (Name: 'DETAILLOWEST'; Text: @DETAILLOWEST; Run: 2),
    (Name: 'GAMMALVL0'; Text: @GAMMALVL0; Run: 2),
    (Name: 'GAMMALVL1'; Text: @GAMMALVL1; Run: 2),
    (Name: 'GAMMALVL2'; Text: @GAMMALVL2; Run: 2),
    (Name: 'GAMMALVL3'; Text: @GAMMALVL3; Run: 2),
    (Name: 'GAMMALVL4'; Text: @GAMMALVL4; Run: 2),
    (Name: 'EMPTYSTRING'; Text: @EMPTYSTRING; Run: 2),
    (Name: 'D_DEVSTR'; Text: @D_DEVSTR; Run: 2),
    (Name: 'D_CDROM'; Text: @D_CDROM; Run: 2),
    (Name: 'PRESSKEY'; Text: @PRESSKEY; Run: 2),
    (Name: 'PRESSYN'; Text: @PRESSYN; Run: 2),
    (Name: 'LOADNET'; Text: @LOADNET; Run: 2),
    (Name: 'QLOADNET'; Text: @QLOADNET; Run: 2),
    (Name: 'QSAVESPOT'; Text: @QSAVESPOT; Run: 2),
    (Name: 'SAVEDEAD'; Text: @SAVEDEAD; Run: 2),
    (Name: 'QSPROMPT'; Text: @QSPROMPT; Run: 2),
    (Name: 'QLPROMPT'; Text: @QLPROMPT; Run: 2),
    (Name: 'SNEWGAME'; Text: @SNEWGAME; Run: 2),
    (Name: 'SNIGHTMARE'; Text: @SNIGHTMARE; Run: 2),
    (Name: 'SWSTRING'; Text: @SWSTRING; Run: 2),
    (Name: 'MSGOFF'; Text: @MSGOFF; Run: 2),
    (Name: 'MSGON'; Text: @MSGON; Run: 2),
    (Name: 'NETEND'; Text: @NETEND; Run: 2),
    (Name: 'SENDGAME'; Text: @SENDGAME; Run: 2),
    (Name: 'DOSY'; Text: @DOSY; Run: 2),
    (Name: 'PD_BLUEO'; Text: @PD_BLUEO; Run: 2),
    (Name: 'PD_REDO'; Text: @PD_REDO; Run: 2),
    (Name: 'PD_YELLOWO'; Text: @PD_YELLOWO; Run: 2),
    (Name: 'PD_BLUEK'; Text: @PD_BLUEK; Run: 2),
    (Name: 'PD_REDK'; Text: @PD_REDK; Run: 2),
    (Name: 'PD_YELLOWK'; Text: @PD_YELLOWK; Run: 2),
    (Name: 'PD_BLUEC'; Text: @PD_BLUEC; Run: 2),
    (Name: 'PD_REDC'; Text: @PD_REDC; Run: 2),
    (Name: 'PD_YELLOWC'; Text: @PD_YELLOWC; Run: 2),
    (Name: 'PD_BLUES'; Text: @PD_BLUES; Run: 2),
    (Name: 'PD_REDS'; Text: @PD_REDS; Run: 2),
    (Name: 'PD_YELLOWS'; Text: @PD_YELLOWS; Run: 2),
    (Name: 'PD_ANY'; Text: @PD_ANY; Run: 2),
    (Name: 'PD_ALL3'; Text: @PD_ALL3; Run: 2),
    (Name: 'PD_ALL6'; Text: @PD_ALL6; Run: 2),
    (Name: 'GGSAVED'; Text: @GGSAVED; Run: 2));

class function TLegacyDoomTexts.Variables: TArray<TVariable>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(CVariables));
  for LIndex := Low(CVariables) to High(CVariables) do
    Result[LIndex] := CVariables[LIndex];
end;

class function TLegacyDoomTexts.Entries: TArray<TEntry>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(CEntries));
  for LIndex := Low(CEntries) to High(CEntries) do
    Result[LIndex] := CEntries[LIndex];
end;

end.
