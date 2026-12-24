{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the texts of Hexen - THexenTexts against the variables }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Dehacked.HexenTexts;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework, xn_strings, DelphiDoom.Tests.Dehacked.HexenTextsLegacy;

type
  /// <summary>
  ///   Issue #278: the texts of Hexen that DEHACKED/BEX changes by name passed from the variables and typed constants
  ///   of xn_strings to THexenTexts, and the DEH_AddString calls of deh_main with their addresses to the typed table
  ///   of THexenTexts. Unlike Doom, deh_main also registers the copies of some texts made by the initialization of
  ///   xn_strings (FOURTHWEAPONTEXT_n, WEAPONPIECETEXT_n, TXT_GOTKEY_n, TXT_ARTI*): those arrays stay data, and the
  ///   whole sequence of the entries of xn_strings (texts and copies) must stay the same, because a [Text]
  ///   replacement changes the first entry with the old value. For every name the old mechanism
  ///   (TLegacyHexenTexts, copied from the base commit) and the new one must give the same initial value, the same
  ///   entries in the same order and the same change after a replacement
  /// </summary>
  [TestFixture]
  [Category('dehacked')]
  TTestDehackedHexenTexts = class(TObject)
  strict private
    FLegacyTexts: TArray<TLegacyHexenTexts.TVariable>;
    FLegacyCopies: TArray<TLegacyHexenTexts.TVariable>;
    FLegacyEntries: TArray<TLegacyHexenTexts.TEntry>;
    FNewTexts: TArray<TLegacyHexenTexts.TVariable>;
    FNewCopies: TArray<TLegacyHexenTexts.TVariable>;
    FNewEntries: TArray<TLegacyHexenTexts.TEntry>;
    // the texts and the copies together: what a replacement can change
    FLegacyAll: TArray<TLegacyHexenTexts.TVariable>;
    FNewAll: TArray<TLegacyHexenTexts.TVariable>;
    FLegacySaved: TArray<string>;
    FNewSaved: TArray<string>;
    class function ToArray(const AVariables: array of TLegacyHexenTexts.TVariable):
      TArray<TLegacyHexenTexts.TVariable>; static;
    class function Join(const AFirst, ASecond: TArray<TLegacyHexenTexts.TVariable>):
      TArray<TLegacyHexenTexts.TVariable>; static;
    class function NewSequence: TArray<TLegacyHexenTexts.TEntry>; static;
    class function NameOf(const AVariables: TArray<TLegacyHexenTexts.TVariable>; AText: PString): string; static;
    class function Snapshot(const AVariables: TArray<TLegacyHexenTexts.TVariable>): TArray<string>; static;
    class procedure Restore(const AVariables: TArray<TLegacyHexenTexts.TVariable>;
      const AValues: TArray<string>); static;
    class function Changed(const AVariables: TArray<TLegacyHexenTexts.TVariable>;
      const ABefore: TArray<string>): string; static;
    class function CodeUnits(const AText: string): string; static;
    class function FirstByName(const AEntries: TArray<TLegacyHexenTexts.TEntry>; const AName: string): Integer; static;
    class function FirstByValue(const AEntries: TArray<TLegacyHexenTexts.TEntry>; const AValue: string): Integer;
      static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure DovrebbeAvereGliStessiTestiConGliStessiValori;

    [Test]
    procedure DovrebbeAvereLeStesseCopieNegliArray;

    [Test]
    procedure DovrebbeTenereLeCopieSeparateDaiTesti;

    [Test]
    procedure DovrebbeAvereSoloTestiAscii;

    [Test]
    procedure DovrebbeDareGliStessiNomiNelloStessoOrdineEGruppo;

    [Test]
    procedure DovrebbeDareLaStessaSequenzaDiTestiECopie;

    [Test]
    procedure DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerNome;

    [Test]
    procedure DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerTesto;

    [Test]
    procedure DovrebbeSuperareIlControlloDellaTabella;
  end;

implementation

uses
  doomdef,
  DelphiDoom.Dehacked.Text;

// every text of THexenTexts by its name, to read the new side by name (the class constants have no RTTI)
{$TYPEDADDRESS ON}
const
  CNewTexts: array[0..164] of TLegacyHexenTexts.TVariable = (
    (Name: 'D_DEVSTR'; Text: @THexenTexts.D_DEVSTR),
    (Name: 'D_CDROM'; Text: @THexenTexts.D_CDROM),
    (Name: 'PRESSKEY'; Text: @THexenTexts.PRESSKEY),
    (Name: 'PRESSYN'; Text: @THexenTexts.PRESSYN),
    (Name: 'QUITMSG'; Text: @THexenTexts.QUITMSG),
    (Name: 'LOADNET'; Text: @THexenTexts.LOADNET),
    (Name: 'QLOADNET'; Text: @THexenTexts.QLOADNET),
    (Name: 'QSAVESPOT'; Text: @THexenTexts.QSAVESPOT),
    (Name: 'SAVEDEAD'; Text: @THexenTexts.SAVEDEAD),
    (Name: 'QSPROMPT'; Text: @THexenTexts.QSPROMPT),
    (Name: 'QLPROMPT'; Text: @THexenTexts.QLPROMPT),
    (Name: 'SNEWGAME'; Text: @THexenTexts.SNEWGAME),
    (Name: 'SNIGHTMARE'; Text: @THexenTexts.SNIGHTMARE),
    (Name: 'MSGOFF'; Text: @THexenTexts.MSGOFF),
    (Name: 'MSGON'; Text: @THexenTexts.MSGON),
    (Name: 'NETEND'; Text: @THexenTexts.NETEND),
    (Name: 'SENDGAME'; Text: @THexenTexts.SENDGAME),
    (Name: 'DOSY'; Text: @THexenTexts.DOSY),
    (Name: 'DETAILULTRA'; Text: @THexenTexts.DETAILULTRA),
    (Name: 'DETAILHI'; Text: @THexenTexts.DETAILHI),
    (Name: 'DETAILNORM'; Text: @THexenTexts.DETAILNORM),
    (Name: 'DETAILMED'; Text: @THexenTexts.DETAILMED),
    (Name: 'DETAILLOW'; Text: @THexenTexts.DETAILLOW),
    (Name: 'DETAILLOWEST'; Text: @THexenTexts.DETAILLOWEST),
    (Name: 'GAMMALVL0'; Text: @THexenTexts.GAMMALVL0),
    (Name: 'GAMMALVL1'; Text: @THexenTexts.GAMMALVL1),
    (Name: 'GAMMALVL2'; Text: @THexenTexts.GAMMALVL2),
    (Name: 'GAMMALVL3'; Text: @THexenTexts.GAMMALVL3),
    (Name: 'GAMMALVL4'; Text: @THexenTexts.GAMMALVL4),
    (Name: 'EMPTYSTRING'; Text: @THexenTexts.EMPTYSTRING),
    (Name: 'TXT_MANA_1'; Text: @THexenTexts.TXT_MANA_1),
    (Name: 'TXT_MANA_2'; Text: @THexenTexts.TXT_MANA_2),
    (Name: 'TXT_MANA_BOTH'; Text: @THexenTexts.TXT_MANA_BOTH),
    (Name: 'TXT_KEY_STEEL'; Text: @THexenTexts.TXT_KEY_STEEL),
    (Name: 'TXT_KEY_CAVE'; Text: @THexenTexts.TXT_KEY_CAVE),
    (Name: 'TXT_KEY_AXE'; Text: @THexenTexts.TXT_KEY_AXE),
    (Name: 'TXT_KEY_FIRE'; Text: @THexenTexts.TXT_KEY_FIRE),
    (Name: 'TXT_KEY_EMERALD'; Text: @THexenTexts.TXT_KEY_EMERALD),
    (Name: 'TXT_KEY_DUNGEON'; Text: @THexenTexts.TXT_KEY_DUNGEON),
    (Name: 'TXT_KEY_SILVER'; Text: @THexenTexts.TXT_KEY_SILVER),
    (Name: 'TXT_KEY_RUSTED'; Text: @THexenTexts.TXT_KEY_RUSTED),
    (Name: 'TXT_KEY_HORN'; Text: @THexenTexts.TXT_KEY_HORN),
    (Name: 'TXT_KEY_SWAMP'; Text: @THexenTexts.TXT_KEY_SWAMP),
    (Name: 'TXT_KEY_CASTLE'; Text: @THexenTexts.TXT_KEY_CASTLE),
    (Name: 'TXT_ARTIINVULNERABILITY'; Text: @THexenTexts.TXT_ARTIINVULNERABILITY),
    (Name: 'TXT_ARTIHEALTH'; Text: @THexenTexts.TXT_ARTIHEALTH),
    (Name: 'TXT_ARTISUPERHEALTH'; Text: @THexenTexts.TXT_ARTISUPERHEALTH),
    (Name: 'TXT_ARTISUMMON'; Text: @THexenTexts.TXT_ARTISUMMON),
    (Name: 'TXT_ARTITORCH'; Text: @THexenTexts.TXT_ARTITORCH),
    (Name: 'TXT_ARTIEGG'; Text: @THexenTexts.TXT_ARTIEGG),
    (Name: 'TXT_ARTIFLY'; Text: @THexenTexts.TXT_ARTIFLY),
    (Name: 'TXT_ARTITELEPORT'; Text: @THexenTexts.TXT_ARTITELEPORT),
    (Name: 'TXT_ARTIPOISONBAG'; Text: @THexenTexts.TXT_ARTIPOISONBAG),
    (Name: 'TXT_ARTITELEPORTOTHER'; Text: @THexenTexts.TXT_ARTITELEPORTOTHER),
    (Name: 'TXT_ARTISPEED'; Text: @THexenTexts.TXT_ARTISPEED),
    (Name: 'TXT_ARTIBOOSTMANA'; Text: @THexenTexts.TXT_ARTIBOOSTMANA),
    (Name: 'TXT_ARTIBOOSTARMOR'; Text: @THexenTexts.TXT_ARTIBOOSTARMOR),
    (Name: 'TXT_ARTIBLASTRADIUS'; Text: @THexenTexts.TXT_ARTIBLASTRADIUS),
    (Name: 'TXT_ARTIHEALINGRADIUS'; Text: @THexenTexts.TXT_ARTIHEALINGRADIUS),
    (Name: 'TXT_ARTIALL'; Text: @THexenTexts.TXT_ARTIALL),
    (Name: 'TXT_ARTIALLPUZZLE'; Text: @THexenTexts.TXT_ARTIALLPUZZLE),
    (Name: 'TXT_ARTIPUZZSKULL'; Text: @THexenTexts.TXT_ARTIPUZZSKULL),
    (Name: 'TXT_ARTIPUZZGEMBIG'; Text: @THexenTexts.TXT_ARTIPUZZGEMBIG),
    (Name: 'TXT_ARTIPUZZGEMRED'; Text: @THexenTexts.TXT_ARTIPUZZGEMRED),
    (Name: 'TXT_ARTIPUZZGEMGREEN1'; Text: @THexenTexts.TXT_ARTIPUZZGEMGREEN1),
    (Name: 'TXT_ARTIPUZZGEMGREEN2'; Text: @THexenTexts.TXT_ARTIPUZZGEMGREEN2),
    (Name: 'TXT_ARTIPUZZGEMBLUE1'; Text: @THexenTexts.TXT_ARTIPUZZGEMBLUE1),
    (Name: 'TXT_ARTIPUZZGEMBLUE2'; Text: @THexenTexts.TXT_ARTIPUZZGEMBLUE2),
    (Name: 'TXT_ARTIPUZZBOOK1'; Text: @THexenTexts.TXT_ARTIPUZZBOOK1),
    (Name: 'TXT_ARTIPUZZBOOK2'; Text: @THexenTexts.TXT_ARTIPUZZBOOK2),
    (Name: 'TXT_ARTIPUZZSKULL2'; Text: @THexenTexts.TXT_ARTIPUZZSKULL2),
    (Name: 'TXT_ARTIPUZZFWEAPON'; Text: @THexenTexts.TXT_ARTIPUZZFWEAPON),
    (Name: 'TXT_ARTIPUZZCWEAPON'; Text: @THexenTexts.TXT_ARTIPUZZCWEAPON),
    (Name: 'TXT_ARTIPUZZMWEAPON'; Text: @THexenTexts.TXT_ARTIPUZZMWEAPON),
    (Name: 'TXT_ARTIPUZZGEAR'; Text: @THexenTexts.TXT_ARTIPUZZGEAR),
    (Name: 'TXT_USEPUZZLEFAILED'; Text: @THexenTexts.TXT_USEPUZZLEFAILED),
    (Name: 'TXT_ITEMHEALTH'; Text: @THexenTexts.TXT_ITEMHEALTH),
    (Name: 'TXT_ITEMBAGOFHOLDING'; Text: @THexenTexts.TXT_ITEMBAGOFHOLDING),
    (Name: 'TXT_ITEMSHIELD1'; Text: @THexenTexts.TXT_ITEMSHIELD1),
    (Name: 'TXT_ITEMSHIELD2'; Text: @THexenTexts.TXT_ITEMSHIELD2),
    (Name: 'TXT_ITEMSUPERMAP'; Text: @THexenTexts.TXT_ITEMSUPERMAP),
    (Name: 'TXT_ARMOR1'; Text: @THexenTexts.TXT_ARMOR1),
    (Name: 'TXT_ARMOR2'; Text: @THexenTexts.TXT_ARMOR2),
    (Name: 'TXT_ARMOR3'; Text: @THexenTexts.TXT_ARMOR3),
    (Name: 'TXT_ARMOR4'; Text: @THexenTexts.TXT_ARMOR4),
    (Name: 'TXT_WEAPON_F2'; Text: @THexenTexts.TXT_WEAPON_F2),
    (Name: 'TXT_WEAPON_F3'; Text: @THexenTexts.TXT_WEAPON_F3),
    (Name: 'TXT_WEAPON_F4'; Text: @THexenTexts.TXT_WEAPON_F4),
    (Name: 'TXT_WEAPON_C2'; Text: @THexenTexts.TXT_WEAPON_C2),
    (Name: 'TXT_WEAPON_C3'; Text: @THexenTexts.TXT_WEAPON_C3),
    (Name: 'TXT_WEAPON_C4'; Text: @THexenTexts.TXT_WEAPON_C4),
    (Name: 'TXT_WEAPON_M2'; Text: @THexenTexts.TXT_WEAPON_M2),
    (Name: 'TXT_WEAPON_M3'; Text: @THexenTexts.TXT_WEAPON_M3),
    (Name: 'TXT_WEAPON_M4'; Text: @THexenTexts.TXT_WEAPON_M4),
    (Name: 'TXT_QUIETUS_PIECE'; Text: @THexenTexts.TXT_QUIETUS_PIECE),
    (Name: 'TXT_WRAITHVERGE_PIECE'; Text: @THexenTexts.TXT_WRAITHVERGE_PIECE),
    (Name: 'TXT_BLOODSCOURGE_PIECE'; Text: @THexenTexts.TXT_BLOODSCOURGE_PIECE),
    (Name: 'TXT_CHEATGODON'; Text: @THexenTexts.TXT_CHEATGODON),
    (Name: 'TXT_CHEATGODOFF'; Text: @THexenTexts.TXT_CHEATGODOFF),
    (Name: 'TXT_CHEATNOCLIPON'; Text: @THexenTexts.TXT_CHEATNOCLIPON),
    (Name: 'TXT_CHEATNOCLIPOFF'; Text: @THexenTexts.TXT_CHEATNOCLIPOFF),
    (Name: 'TXT_CHEATWEAPONS'; Text: @THexenTexts.TXT_CHEATWEAPONS),
    (Name: 'TXT_CHEATFLIGHTON'; Text: @THexenTexts.TXT_CHEATFLIGHTON),
    (Name: 'TXT_CHEATFLIGHTOFF'; Text: @THexenTexts.TXT_CHEATFLIGHTOFF),
    (Name: 'TXT_CHEATPOWERON'; Text: @THexenTexts.TXT_CHEATPOWERON),
    (Name: 'TXT_CHEATPOWEROFF'; Text: @THexenTexts.TXT_CHEATPOWEROFF),
    (Name: 'TXT_CHEATHEALTH'; Text: @THexenTexts.TXT_CHEATHEALTH),
    (Name: 'TXT_CHEATKEYS'; Text: @THexenTexts.TXT_CHEATKEYS),
    (Name: 'TXT_CHEATSOUNDON'; Text: @THexenTexts.TXT_CHEATSOUNDON),
    (Name: 'TXT_CHEATSOUNDOFF'; Text: @THexenTexts.TXT_CHEATSOUNDOFF),
    (Name: 'TXT_CHEATTICKERON'; Text: @THexenTexts.TXT_CHEATTICKERON),
    (Name: 'TXT_CHEATTICKEROFF'; Text: @THexenTexts.TXT_CHEATTICKEROFF),
    (Name: 'TXT_CHEATARTIFACTS1'; Text: @THexenTexts.TXT_CHEATARTIFACTS1),
    (Name: 'TXT_CHEATARTIFACTS2'; Text: @THexenTexts.TXT_CHEATARTIFACTS2),
    (Name: 'TXT_CHEATARTIFACTS3'; Text: @THexenTexts.TXT_CHEATARTIFACTS3),
    (Name: 'TXT_CHEATARTIFACTSFAIL'; Text: @THexenTexts.TXT_CHEATARTIFACTSFAIL),
    (Name: 'TXT_CHEATWARP'; Text: @THexenTexts.TXT_CHEATWARP),
    (Name: 'TXT_CHEATSCREENSHOT'; Text: @THexenTexts.TXT_CHEATSCREENSHOT),
    (Name: 'TXT_CHEATCHICKENON'; Text: @THexenTexts.TXT_CHEATCHICKENON),
    (Name: 'TXT_CHEATCHICKENOFF'; Text: @THexenTexts.TXT_CHEATCHICKENOFF),
    (Name: 'TXT_CHEATMASSACRE'; Text: @THexenTexts.TXT_CHEATMASSACRE),
    (Name: 'TXT_CHEATIDDQD'; Text: @THexenTexts.TXT_CHEATIDDQD),
    (Name: 'TXT_CHEATIDKFA'; Text: @THexenTexts.TXT_CHEATIDKFA),
    (Name: 'TXT_CHEATPIG'; Text: @THexenTexts.TXT_CHEATPIG),
    (Name: 'MSGSECRETSECTOR'; Text: @THexenTexts.MSGSECRETSECTOR),
    (Name: 'GGSAVED'; Text: @THexenTexts.GGSAVED),
    (Name: 'GACCESSDENIEDDEMO'; Text: @THexenTexts.GACCESSDENIEDDEMO),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @THexenTexts.HUSTR_TALKTOSELF1),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @THexenTexts.HUSTR_TALKTOSELF2),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @THexenTexts.HUSTR_TALKTOSELF3),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @THexenTexts.HUSTR_TALKTOSELF4),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @THexenTexts.HUSTR_TALKTOSELF5),
    (Name: 'HUSTR_MESSAGESENT'; Text: @THexenTexts.HUSTR_MESSAGESENT),
    (Name: 'HUSTR_MSGU'; Text: @THexenTexts.HUSTR_MSGU),
    (Name: 'HUSTR_PLRGREEN'; Text: @THexenTexts.HUSTR_PLRGREEN),
    (Name: 'HUSTR_PLRINDIGO'; Text: @THexenTexts.HUSTR_PLRINDIGO),
    (Name: 'HUSTR_PLRBROWN'; Text: @THexenTexts.HUSTR_PLRBROWN),
    (Name: 'HUSTR_PLRRED'; Text: @THexenTexts.HUSTR_PLRRED),
    (Name: 'HUSTR_KEYGREEN'; Text: @THexenTexts.HUSTR_KEYGREEN),
    (Name: 'HUSTR_KEYINDIGO'; Text: @THexenTexts.HUSTR_KEYINDIGO),
    (Name: 'HUSTR_KEYBROWN'; Text: @THexenTexts.HUSTR_KEYBROWN),
    (Name: 'HUSTR_KEYRED'; Text: @THexenTexts.HUSTR_KEYRED),
    (Name: 'AMSTR_FOLLOWON'; Text: @THexenTexts.AMSTR_FOLLOWON),
    (Name: 'AMSTR_FOLLOWOFF'; Text: @THexenTexts.AMSTR_FOLLOWOFF),
    (Name: 'AMSTR_GRIDON'; Text: @THexenTexts.AMSTR_GRIDON),
    (Name: 'AMSTR_GRIDOFF'; Text: @THexenTexts.AMSTR_GRIDOFF),
    (Name: 'AMSTR_ROTATEON'; Text: @THexenTexts.AMSTR_ROTATEON),
    (Name: 'AMSTR_ROTATEOFF'; Text: @THexenTexts.AMSTR_ROTATEOFF),
    (Name: 'AMSTR_MARKEDSPOT'; Text: @THexenTexts.AMSTR_MARKEDSPOT),
    (Name: 'AMSTR_MARKSCLEARED'; Text: @THexenTexts.AMSTR_MARKSCLEARED),
    (Name: 'STSTR_MUS'; Text: @THexenTexts.STSTR_MUS),
    (Name: 'STSTR_NOMUS'; Text: @THexenTexts.STSTR_NOMUS),
    (Name: 'STSTR_LGON'; Text: @THexenTexts.STSTR_LGON),
    (Name: 'STSTR_LGOFF'; Text: @THexenTexts.STSTR_LGOFF),
    (Name: 'STSTR_KFAADDED'; Text: @THexenTexts.STSTR_KFAADDED),
    (Name: 'STSTR_NCON'; Text: @THexenTexts.STSTR_NCON),
    (Name: 'STSTR_NCOFF'; Text: @THexenTexts.STSTR_NCOFF),
    (Name: 'STSTR_CHOPPERS'; Text: @THexenTexts.STSTR_CHOPPERS),
    (Name: 'STSTR_CLEV'; Text: @THexenTexts.STSTR_CLEV),
    (Name: 'STSTR_WLEV'; Text: @THexenTexts.STSTR_WLEV),
    (Name: 'MSG_MODIFIEDGAME'; Text: @THexenTexts.MSG_MODIFIEDGAME),
    (Name: 'MSG_SHAREWARE'; Text: @THexenTexts.MSG_SHAREWARE),
    (Name: 'MSG_COMMERCIAL'; Text: @THexenTexts.MSG_COMMERCIAL),
    (Name: 'MSG_HEXDD'; Text: @THexenTexts.MSG_HEXDD),
    (Name: 'MSG_UNDETERMINED'; Text: @THexenTexts.MSG_UNDETERMINED));
{$TYPEDADDRESS OFF}

// the elements of the arrays of xn_strings, in the order of TLegacyHexenTexts.Copies
{$TYPEDADDRESS ON}
const
  CNewCopies: array[0..54] of TLegacyHexenTexts.TVariable = (
    (Name: 'TextKeyMessages[0]'; Text: @TGameDefState.TextKeyMessages[0]),
    (Name: 'TextKeyMessages[1]'; Text: @TGameDefState.TextKeyMessages[1]),
    (Name: 'TextKeyMessages[2]'; Text: @TGameDefState.TextKeyMessages[2]),
    (Name: 'TextKeyMessages[3]'; Text: @TGameDefState.TextKeyMessages[3]),
    (Name: 'TextKeyMessages[4]'; Text: @TGameDefState.TextKeyMessages[4]),
    (Name: 'TextKeyMessages[5]'; Text: @TGameDefState.TextKeyMessages[5]),
    (Name: 'TextKeyMessages[6]'; Text: @TGameDefState.TextKeyMessages[6]),
    (Name: 'TextKeyMessages[7]'; Text: @TGameDefState.TextKeyMessages[7]),
    (Name: 'TextKeyMessages[8]'; Text: @TGameDefState.TextKeyMessages[8]),
    (Name: 'TextKeyMessages[9]'; Text: @TGameDefState.TextKeyMessages[9]),
    (Name: 'TextKeyMessages[10]'; Text: @TGameDefState.TextKeyMessages[10]),
    (Name: 'startmsg[0]'; Text: @THexenTexts.startmsg[0]),
    (Name: 'startmsg[1]'; Text: @THexenTexts.startmsg[1]),
    (Name: 'startmsg[2]'; Text: @THexenTexts.startmsg[2]),
    (Name: 'startmsg[3]'; Text: @THexenTexts.startmsg[3]),
    (Name: 'startmsg[4]'; Text: @THexenTexts.startmsg[4]),
    (Name: 'fourthWeaponText[0]'; Text: @THexenTexts.fourthWeaponText[0]),
    (Name: 'fourthWeaponText[1]'; Text: @THexenTexts.fourthWeaponText[1]),
    (Name: 'fourthWeaponText[2]'; Text: @THexenTexts.fourthWeaponText[2]),
    (Name: 'weaponPieceText[0]'; Text: @THexenTexts.weaponPieceText[0]),
    (Name: 'weaponPieceText[1]'; Text: @THexenTexts.weaponPieceText[1]),
    (Name: 'weaponPieceText[2]'; Text: @THexenTexts.weaponPieceText[2]),
    (Name: 'artifactMessages[0]'; Text: @THexenTexts.artifactMessages[0]),
    (Name: 'artifactMessages[1]'; Text: @THexenTexts.artifactMessages[1]),
    (Name: 'artifactMessages[2]'; Text: @THexenTexts.artifactMessages[2]),
    (Name: 'artifactMessages[3]'; Text: @THexenTexts.artifactMessages[3]),
    (Name: 'artifactMessages[4]'; Text: @THexenTexts.artifactMessages[4]),
    (Name: 'artifactMessages[5]'; Text: @THexenTexts.artifactMessages[5]),
    (Name: 'artifactMessages[6]'; Text: @THexenTexts.artifactMessages[6]),
    (Name: 'artifactMessages[7]'; Text: @THexenTexts.artifactMessages[7]),
    (Name: 'artifactMessages[8]'; Text: @THexenTexts.artifactMessages[8]),
    (Name: 'artifactMessages[9]'; Text: @THexenTexts.artifactMessages[9]),
    (Name: 'artifactMessages[10]'; Text: @THexenTexts.artifactMessages[10]),
    (Name: 'artifactMessages[11]'; Text: @THexenTexts.artifactMessages[11]),
    (Name: 'artifactMessages[12]'; Text: @THexenTexts.artifactMessages[12]),
    (Name: 'artifactMessages[13]'; Text: @THexenTexts.artifactMessages[13]),
    (Name: 'artifactMessages[14]'; Text: @THexenTexts.artifactMessages[14]),
    (Name: 'artifactMessages[15]'; Text: @THexenTexts.artifactMessages[15]),
    (Name: 'artifactMessages[16]'; Text: @THexenTexts.artifactMessages[16]),
    (Name: 'artifactMessages[17]'; Text: @THexenTexts.artifactMessages[17]),
    (Name: 'artifactMessages[18]'; Text: @THexenTexts.artifactMessages[18]),
    (Name: 'artifactMessages[19]'; Text: @THexenTexts.artifactMessages[19]),
    (Name: 'artifactMessages[20]'; Text: @THexenTexts.artifactMessages[20]),
    (Name: 'artifactMessages[21]'; Text: @THexenTexts.artifactMessages[21]),
    (Name: 'artifactMessages[22]'; Text: @THexenTexts.artifactMessages[22]),
    (Name: 'artifactMessages[23]'; Text: @THexenTexts.artifactMessages[23]),
    (Name: 'artifactMessages[24]'; Text: @THexenTexts.artifactMessages[24]),
    (Name: 'artifactMessages[25]'; Text: @THexenTexts.artifactMessages[25]),
    (Name: 'artifactMessages[26]'; Text: @THexenTexts.artifactMessages[26]),
    (Name: 'artifactMessages[27]'; Text: @THexenTexts.artifactMessages[27]),
    (Name: 'artifactMessages[28]'; Text: @THexenTexts.artifactMessages[28]),
    (Name: 'artifactMessages[29]'; Text: @THexenTexts.artifactMessages[29]),
    (Name: 'artifactMessages[30]'; Text: @THexenTexts.artifactMessages[30]),
    (Name: 'artifactMessages[31]'; Text: @THexenTexts.artifactMessages[31]),
    (Name: 'artifactMessages[32]'; Text: @THexenTexts.artifactMessages[32]));
{$TYPEDADDRESS OFF}

const
  // the DEH names of the copies of the artifacts, as deh_main gives them to artifactMessages[1..32]
  CArtifactNames: array[1..32] of string = (
    'TXT_ARTIINVULNERABILITY', 'TXT_ARTIHEALTH', 'TXT_ARTISUPERHEALTH', 'TXT_ARTIHEALINGRADIUS', 'TXT_ARTISUMMON',
    'TXT_ARTITORCH', 'TXT_ARTIEGG', 'TXT_ARTIFLY', 'TXT_ARTIBLASTRADIUS', 'TXT_ARTIPOISONBAG',
    'TXT_ARTITELEPORTOTHER', 'TXT_ARTISPEED', 'TXT_ARTIBOOSTMANA', 'TXT_ARTIBOOSTARMOR', 'TXT_ARTITELEPORT',
    'TXT_ARTIPUZZSKULL', 'TXT_ARTIPUZZGEMBIG', 'TXT_ARTIPUZZGEMRED', 'TXT_ARTIPUZZGEMGREEN1',
    'TXT_ARTIPUZZGEMGREEN2', 'TXT_ARTIPUZZGEMBLUE1', 'TXT_ARTIPUZZGEMBLUE2', 'TXT_ARTIPUZZBOOK1',
    'TXT_ARTIPUZZBOOK2', 'TXT_ARTIPUZZSKULL2', 'TXT_ARTIPUZZFWEAPON', 'TXT_ARTIPUZZCWEAPON', 'TXT_ARTIPUZZMWEAPON',
    'TXT_ARTIPUZZGEAR', 'TXT_ARTIPUZZGEAR', 'TXT_ARTIPUZZGEAR', 'TXT_ARTIPUZZGEAR');

  // a text that no default has, with an escape that the DEH conversion turns into a line break
  CSentinel = 'Prova #278\nseconda riga';

  CTextCount = 165;
  CCopyCount = 55;
  CTableCount = 116;
  CSequenceCount = 175;

class function TTestDehackedHexenTexts.ToArray(const AVariables: array of TLegacyHexenTexts.TVariable):
  TArray<TLegacyHexenTexts.TVariable>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AVariables));
  for LIndex := 0 to High(AVariables) do
    Result[LIndex] := AVariables[LIndex];
end;

class function TTestDehackedHexenTexts.Join(const AFirst, ASecond: TArray<TLegacyHexenTexts.TVariable>):
  TArray<TLegacyHexenTexts.TVariable>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AFirst) + Length(ASecond));
  for LIndex := 0 to High(AFirst) do
    Result[LIndex] := AFirst[LIndex];
  for LIndex := 0 to High(ASecond) do
    Result[Length(AFirst) + LIndex] := ASecond[LIndex];
end;

class function TTestDehackedHexenTexts.NewSequence: TArray<TLegacyHexenTexts.TEntry>;
var
  LCount: Integer;

  procedure Add(const AName: string; AText: PString; ARun: Integer);
  begin
    if LCount = Length(Result) then
      SetLength(Result, LCount + 64);
    Result[LCount].Name := AName;
    Result[LCount].Text := AText;
    Result[LCount].Run := ARun;
    Inc(LCount);
  end;

  procedure AddGroup(AGroup: THexenTexts.TGroup);
  var
    LIndex: Integer;
    LEntry: THexenTexts.TEntry;
  begin
    for LIndex := 0 to THexenTexts.EntryCount - 1 do
    begin
      LEntry := THexenTexts.Entry(LIndex);
      if LEntry.Group = AGroup then
        Add(LEntry.Name, LEntry.Text, Ord(AGroup));
    end;
  end;

var
  LIndex: Integer;
begin
  // the order of DEH_Init of deh_main, restricted to the entries of xn_strings: the copies are registered by
  // deh_main with the same lines as before, the texts by DEH_AddHexenTexts with a group
  LCount := 0;
  for LIndex := 0 to 2 do
    Add('FOURTHWEAPONTEXT_' + IntToStr(LIndex), @THexenTexts.fourthWeaponText[LIndex], -1);
  for LIndex := 0 to 2 do
    Add('WEAPONPIECETEXT_' + IntToStr(LIndex), @THexenTexts.weaponPieceText[LIndex], -1);
  AddGroup(THexenTexts.TGroup.QuitMessage);
  for LIndex := 0 to NUM_STARTUPMESSAGES - 1 do
  begin
    Add('STARTUP' + IntToStr(LIndex), @THexenTexts.startmsg[LIndex], -1);
    Add('STARTUP' + Format('%.2d', [LIndex]), @THexenTexts.startmsg[LIndex], -1);
  end;
  AddGroup(THexenTexts.TGroup.HudMessages);
  AddGroup(THexenTexts.TGroup.AutomapMessages);
  for LIndex := 0 to High(TGameDefState.TextKeyMessages) do
    Add('TXT_GOTKEY_' + IntToStr(LIndex), @TGameDefState.TextKeyMessages[LIndex], -1);
  for LIndex := Low(CArtifactNames) to High(CArtifactNames) do
    Add(CArtifactNames[LIndex], @THexenTexts.artifactMessages[LIndex], -1);
  AddGroup(THexenTexts.TGroup.GameMessages);
  SetLength(Result, LCount);
end;

class function TTestDehackedHexenTexts.NameOf(const AVariables: TArray<TLegacyHexenTexts.TVariable>;
  AText: PString): string;
var
  LVariable: TLegacyHexenTexts.TVariable;
begin
  for LVariable in AVariables do
    if LVariable.Text = AText then
      Exit(LVariable.Name);
  Result := '<none>';
end;

class function TTestDehackedHexenTexts.Snapshot(const AVariables: TArray<TLegacyHexenTexts.TVariable>):
  TArray<string>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AVariables));
  for LIndex := 0 to High(AVariables) do
    Result[LIndex] := AVariables[LIndex].Text^;
end;

class procedure TTestDehackedHexenTexts.Restore(const AVariables: TArray<TLegacyHexenTexts.TVariable>;
  const AValues: TArray<string>);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(AVariables) do
    AVariables[LIndex].Text^ := AValues[LIndex];
end;

class function TTestDehackedHexenTexts.Changed(const AVariables: TArray<TLegacyHexenTexts.TVariable>;
  const ABefore: TArray<string>): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to High(AVariables) do
    if AVariables[LIndex].Text^ <> ABefore[LIndex] then
      Result := Result + AVariables[LIndex].Name + '=' + CodeUnits(AVariables[LIndex].Text^) + ';';
end;

class function TTestDehackedHexenTexts.CodeUnits(const AText: string): string;
var
  LChar: Char;
begin
  // the code units one by one: two texts that print the same but differ in a byte do not compare equal
  Result := IntToStr(Length(AText)) + ':';
  for LChar in AText do
    Result := Result + IntToHex(Ord(LChar), 4);
end;

class function TTestDehackedHexenTexts.FirstByName(const AEntries: TArray<TLegacyHexenTexts.TEntry>;
  const AName: string): Integer;
var
  LIndex: Integer;
begin
  // as ApplyStrings of TEngineDehackedApplier: the first entry with the name, then break
  for LIndex := 0 to High(AEntries) do
    if AEntries[LIndex].Name = AName then
      Exit(LIndex);
  Result := -1;
end;

class function TTestDehackedHexenTexts.FirstByValue(const AEntries: TArray<TLegacyHexenTexts.TEntry>;
  const AValue: string): Integer;
var
  LIndex: Integer;
begin
  // as ApplyText of TEngineDehackedApplier: the first entry whose value is the old text, then break
  for LIndex := 0 to High(AEntries) do
    if TDehackedText.StringValue(AEntries[LIndex].Text^) = TDehackedText.StringValue(AValue) then
      Exit(LIndex);
  Result := -1;
end;

procedure TTestDehackedHexenTexts.Setup;
begin
  FLegacyTexts := TLegacyHexenTexts.Variables;
  FLegacyCopies := TLegacyHexenTexts.Copies;
  FLegacyEntries := TLegacyHexenTexts.Entries;
  FNewTexts := ToArray(CNewTexts);
  FNewCopies := ToArray(CNewCopies);
  FNewEntries := NewSequence;
  FLegacyAll := Join(FLegacyTexts, FLegacyCopies);
  FNewAll := Join(FNewTexts, FNewCopies);
  FLegacySaved := Snapshot(FLegacyAll);
  FNewSaved := Snapshot(FNewAll);
end;

procedure TTestDehackedHexenTexts.TearDown;
begin
  // the texts and the copies are shared by the whole run: every test leaves them as it found them
  Restore(FLegacyAll, FLegacySaved);
  Restore(FNewAll, FNewSaved);
end;

procedure TTestDehackedHexenTexts.DovrebbeAvereGliStessiTestiConGliStessiValori;
var
  LIndex: Integer;
begin
  Assert.AreEqual(CTextCount, Integer(Length(FLegacyTexts)));
  Assert.AreEqual(Length(FLegacyTexts), Length(FNewTexts));
  for LIndex := 0 to High(FLegacyTexts) do
  begin
    Assert.AreEqual(FLegacyTexts[LIndex].Name, FNewTexts[LIndex].Name);
    Assert.AreEqual(CodeUnits(FLegacyTexts[LIndex].Text^), CodeUnits(FNewTexts[LIndex].Text^),
      FLegacyTexts[LIndex].Name);
  end;
end;

procedure TTestDehackedHexenTexts.DovrebbeAvereLeStesseCopieNegliArray;
var
  LIndex: Integer;
begin
  // the initialization of xn_strings copies the texts into the arrays as the old one did
  Assert.AreEqual(CCopyCount, Integer(Length(FLegacyCopies)));
  Assert.AreEqual(Length(FLegacyCopies), Length(FNewCopies));
  for LIndex := 0 to High(FLegacyCopies) do
  begin
    Assert.AreEqual(FLegacyCopies[LIndex].Name, FNewCopies[LIndex].Name);
    Assert.AreEqual(CodeUnits(FLegacyCopies[LIndex].Text^), CodeUnits(FNewCopies[LIndex].Text^),
      FLegacyCopies[LIndex].Name);
  end;
  Assert.AreEqual('QUIETUS ASSEMBLED', THexenTexts.fourthWeaponText[0]);
  Assert.AreEqual('CLOCK GEAR', THexenTexts.artifactMessages[32]);
end;

procedure TTestDehackedHexenTexts.DovrebbeTenereLeCopieSeparateDaiTesti;
var
  LIndex: Integer;
begin
  // a copy is a string of its own: changing a text after the start does not change its copy, and back
  for LIndex := 0 to High(FLegacyAll) do
  begin
    FLegacyAll[LIndex].Text^ := TDehackedText.CStringToString(CSentinel);
    FNewAll[LIndex].Text^ := TDehackedText.CStringToString(CSentinel);
    Assert.AreEqual(FLegacyAll[LIndex].Name + '=' + CodeUnits(TDehackedText.CStringToString(CSentinel)) + ';',
      Changed(FLegacyAll, FLegacySaved), FLegacyAll[LIndex].Name);
    Assert.AreEqual(Changed(FLegacyAll, FLegacySaved), Changed(FNewAll, FNewSaved), FLegacyAll[LIndex].Name);
    Restore(FLegacyAll, FLegacySaved);
    Restore(FNewAll, FNewSaved);
  end;
end;

procedure TTestDehackedHexenTexts.DovrebbeAvereSoloTestiAscii;
var
  LVariable: TLegacyHexenTexts.TVariable;
  LChar: Char;
begin
  // they are data of the game at 8 bits kept in string: every default fits in a byte and is ASCII
  for LVariable in FNewAll do
    for LChar in LVariable.Text^ do
      Assert.IsTrue(Ord(LChar) < 128, LVariable.Name);
end;

procedure TTestDehackedHexenTexts.DovrebbeDareGliStessiNomiNelloStessoOrdineEGruppo;
var
  LIndex: Integer;
  LTable: Integer;
  LEntry: THexenTexts.TEntry;
begin
  Assert.AreEqual(CTableCount, THexenTexts.EntryCount);
  LTable := 0;
  for LIndex := 0 to High(FLegacyEntries) do
  begin
    if FLegacyEntries[LIndex].Run < 0 then
      Continue;
    LEntry := THexenTexts.Entry(LTable);
    Assert.AreEqual(FLegacyEntries[LIndex].Name, LEntry.Name);
    Assert.AreEqual<Integer>(FLegacyEntries[LIndex].Run, Ord(LEntry.Group), LEntry.Name);
    Assert.AreEqual(NameOf(FLegacyTexts, FLegacyEntries[LIndex].Text), NameOf(FNewTexts, LEntry.Text), LEntry.Name);
    Inc(LTable);
  end;
  Assert.AreEqual(CTableCount, LTable);
end;

procedure TTestDehackedHexenTexts.DovrebbeDareLaStessaSequenzaDiTestiECopie;
var
  LIndex: Integer;
  LOther: Integer;
begin
  Assert.AreEqual(CSequenceCount, Integer(Length(FLegacyEntries)));
  Assert.AreEqual(Length(FLegacyEntries), Length(FNewEntries));
  for LIndex := 0 to High(FLegacyEntries) do
  begin
    Assert.AreEqual(FLegacyEntries[LIndex].Name, FNewEntries[LIndex].Name, IntToStr(LIndex));
    Assert.AreEqual(FLegacyEntries[LIndex].Run, FNewEntries[LIndex].Run, FLegacyEntries[LIndex].Name);
    Assert.AreEqual(NameOf(FLegacyAll, FLegacyEntries[LIndex].Text), NameOf(FNewAll, FNewEntries[LIndex].Text),
      FLegacyEntries[LIndex].Name);
    // the aliases (DETAILHI and DETAILHIGH, STARTUP0 and STARTUP00...) share a variable on both sides, the other
    // names do not
    for LOther := 0 to High(FLegacyEntries) do
      Assert.AreEqual<Boolean>(FLegacyEntries[LIndex].Text = FLegacyEntries[LOther].Text,
        FNewEntries[LIndex].Text = FNewEntries[LOther].Text,
        FLegacyEntries[LIndex].Name + ' ' + FLegacyEntries[LOther].Name);
  end;
end;

procedure TTestDehackedHexenTexts.DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerNome;
var
  LIndex: Integer;
  LLegacyFound: Integer;
  LNewFound: Integer;
  LNewChanged: string;
begin
  // [STRINGS] NAME = text: ApplyStrings writes DEH_CStringToString(text) through the pointer of the first entry
  // with the name
  for LIndex := 0 to High(FLegacyEntries) do
  begin
    LLegacyFound := FirstByName(FLegacyEntries, FLegacyEntries[LIndex].Name);
    LNewFound := FirstByName(FNewEntries, FLegacyEntries[LIndex].Name);
    Assert.AreEqual(LLegacyFound, LNewFound, FLegacyEntries[LIndex].Name);
    FLegacyEntries[LLegacyFound].Text^ := TDehackedText.CStringToString(CSentinel);
    FNewEntries[LNewFound].Text^ := TDehackedText.CStringToString(CSentinel);
    LNewChanged := Changed(FNewAll, FNewSaved);
    Assert.IsNotEmpty(LNewChanged, FLegacyEntries[LIndex].Name);
    Assert.AreEqual(Changed(FLegacyAll, FLegacySaved), LNewChanged, FLegacyEntries[LIndex].Name);
    Restore(FLegacyAll, FLegacySaved);
    Restore(FNewAll, FNewSaved);
  end;
end;

procedure TTestDehackedHexenTexts.DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerTesto;
var
  LIndex: Integer;
  LLegacyFound: Integer;
  LNewFound: Integer;
begin
  // a [Text] block with the old text of every entry: the first entry with that value changes, on both sides (the
  // copies come first for TXT_WEAPON_F4, the pieces and the artifacts)
  for LIndex := 0 to High(FLegacyEntries) do
  begin
    LLegacyFound := FirstByValue(FLegacyEntries, FLegacyEntries[LIndex].Text^);
    LNewFound := FirstByValue(FNewEntries, FNewEntries[LIndex].Text^);
    Assert.AreEqual(LLegacyFound, LNewFound, FLegacyEntries[LIndex].Name);
    FLegacyEntries[LLegacyFound].Text^ := TDehackedText.CStringToString(CSentinel);
    FNewEntries[LNewFound].Text^ := TDehackedText.CStringToString(CSentinel);
    Assert.AreEqual(Changed(FLegacyAll, FLegacySaved), Changed(FNewAll, FNewSaved), FLegacyEntries[LIndex].Name);
    Restore(FLegacyAll, FLegacySaved);
    Restore(FNewAll, FNewSaved);
  end;
end;

procedure TTestDehackedHexenTexts.DovrebbeSuperareIlControlloDellaTabella;
var
  LMessage: string;
begin
  Assert.IsTrue(THexenTexts.TryCheckEntries(LMessage), LMessage);
  Assert.AreEqual('', LMessage);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDehackedHexenTexts);

end.
