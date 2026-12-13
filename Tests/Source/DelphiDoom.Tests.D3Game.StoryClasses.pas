{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - tips, emails, objectives,    }
{  PDAs and the other classes of the story                                     }
{                                                                              }
{  Synthetic maps: no C++ parity.                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.StoryClasses;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Entity, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameStoryClasses = class
  strict private
    FRig: TD3MapRig;
    FPlayer: TD3Player;
    class function EntityText(const AClassName, AName: AnsiString; const AKeys: AnsiString = ''): AnsiString; static;
    procedure Load(const AEntities: AnsiString);
    function Find(const AName: AnsiString): TD3Entity;
    procedure Activate(const AName: AnsiString);
    procedure WalkAway;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A tip stays while the player is near and goes away when it walks off</summary>
    [Test]
    procedure DovrebbeTogliereIlSuggerimentoQuandoIlGiocatoreSiAllontana;
    /// <summary>A second tip waits for the first one to go away</summary>
    [Test]
    procedure DovrebbeRimandareIlSecondoSuggerimento;
    /// <summary>With no PDA an email becomes a tip, gone after five seconds</summary>
    [Test]
    procedure SenzaPdaLaMailDovrebbeDiventareUnSuggerimento;
    /// <summary>With a PDA the email goes to the journal</summary>
    [Test]
    procedure ConIlPdaDovrebbeDareLaMail;
    /// <summary>The primary objective is the text key</summary>
    [Test]
    procedure DovrebbeScrivereLObiettivoPrincipale;
    /// <summary>A target with no script object is skipped</summary>
    [Test]
    procedure NonDovrebbeFareNulaSenzaOggettoDiScript;
    /// <summary>A video CD gives its video and is picked up</summary>
    [Test]
    procedure DovrebbeDareIlVideo;
    /// <summary>A completion does nothing before its objective</summary>
    [Test]
    procedure NonDovrebbeCompletarePrimaDellObiettivo;
    /// <summary>Objective, completion, and both gone once the player walks away</summary>
    [Test]
    procedure DovrebbeDareECompletareLObiettivo;
    /// <summary>The remover takes the item out of the inventory</summary>
    [Test]
    procedure DovrebbeTogliereLOggettoDallInventario;
    /// <summary>The separator and the spline path are only entities</summary>
    [Test]
    procedure DovrebbeGenerareSeparatoreESpline;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.LocationSeparator, DelphiDoom.D3Game.SplinePath;

const
  SMapName = 's';
  SNoScript = 'void main() {}'#10;
  FRAMES_OF_A_SECOND = 64;
  FRAMES_OF_THREE_SECONDS = 192;
  FRAMES_OF_SIX_SECONDS = 384;
  SObjectiveKeys = '"inv_objective" "1"'#10'"objectivetitle" "door"'#10'"objectivetext" "open it"'#10
    + '"screenshot" "door"'#10;

class function TTestD3GameStoryClasses.EntityText(const AClassName, AName, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClassName + '"'#10'"name" "' + AName + '"'#10'"origin" "0 -400 64"'#10
    + AKeys + '}'#10;
end;

procedure TTestD3GameStoryClasses.Setup;
begin
  FRig := TD3MapRig.Create;
  FPlayer := nil;
end;

procedure TTestD3GameStoryClasses.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameStoryClasses.Load(const AEntities: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(True) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FPlayer := FRig.Game.SpawnPlayer(0) as TD3Player;
  FRig.Frames(2);
end;

function TTestD3GameStoryClasses.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FRig.Game.FindEntity(AName);
  Assert.IsTrue(Assigned(Result), string(AName));
end;

procedure TTestD3GameStoryClasses.Activate(const AName: AnsiString);
begin
  Find(AName).ProcessEntityEvent(FRig.Game.GetEvents.Activate, FPlayer);
end;

procedure TTestD3GameStoryClasses.WalkAway;
var
  LOrigin: TIdVec3;
begin
  LOrigin := FPlayer.GetPhysics.GetOrigin;
  LOrigin.X := LOrigin.X + 200;
  FPlayer.SetOrigin(LOrigin);
end;

procedure TTestD3GameStoryClasses.DovrebbeTogliereIlSuggerimentoQuandoIlGiocatoreSiAllontana;
begin
  Load(EntityText('target_tip', 't1', '"text_title" "a"'#10'"text_tip" "b"'#10));
  Activate('t1');
  FRig.Frames(FRAMES_OF_THREE_SECONDS);
  Assert.IsTrue(FPlayer.Journal.TipVisible, 'vicino');
  Assert.AreEqual('b', string(FPlayer.Journal.TipText));
  WalkAway;
  FRig.Frames(FRAMES_OF_A_SECOND);
  Assert.IsFalse(FPlayer.Journal.TipVisible, 'lontano');
end;

procedure TTestD3GameStoryClasses.DovrebbeRimandareIlSecondoSuggerimento;
begin
  Load(EntityText('target_tip', 't1', '"text_tip" "uno"'#10) + EntityText('target_tip', 't2', '"text_tip" "due"'#10));
  Activate('t1');
  Activate('t2');
  Assert.AreEqual('uno', string(FPlayer.Journal.TipText));
  FRig.Frames(FRAMES_OF_THREE_SECONDS);
  WalkAway;
  FRig.Frames(FRAMES_OF_SIX_SECONDS);
  Assert.AreEqual('due', string(FPlayer.Journal.TipText));
end;

procedure TTestD3GameStoryClasses.SenzaPdaLaMailDovrebbeDiventareUnSuggerimento;
begin
  Load(EntityText('target_giveemail', 't1', '"email" "m"'#10'"text_PDANeeded" "pda"'#10));
  Activate('t1');
  Assert.IsTrue(FPlayer.Journal.TipVisible);
  Assert.AreEqual('pda', string(FPlayer.Journal.TipText));
  Assert.AreEqual(0, Integer(FPlayer.Journal.Emails.Count));
  FRig.Frames(FRAMES_OF_SIX_SECONDS);
  Assert.IsFalse(FPlayer.Journal.TipVisible);
end;

procedure TTestD3GameStoryClasses.ConIlPdaDovrebbeDareLaMail;
begin
  Load(EntityText('item_pda', 'p1', '"inv_name" "clearance"'#10) +
    EntityText('target_giveemail', 't1', '"email" "m"'#10));
  Activate('p1');
  Activate('t1');
  Assert.AreEqual('personal', string(FPlayer.Journal.Pdas[0]));
  Assert.AreEqual('clearance', string(FPlayer.Journal.PdaSecurity[0]));
  Assert.AreEqual('m', string(FPlayer.Journal.Emails[0]));
  Assert.IsTrue(Find('p1').IsHidden);
end;

procedure TTestD3GameStoryClasses.DovrebbeScrivereLObiettivoPrincipale;
begin
  Load(EntityText('target_primaryobjective', 't1', '"text" "go"'#10));
  Activate('t1');
  Assert.AreEqual('go', string(FPlayer.Journal.PrimaryObjective));
end;

procedure TTestD3GameStoryClasses.NonDovrebbeFareNulaSenzaOggettoDiScript;
begin
  Load(EntityText('target_callfunction', 't1', '"call" "f"'#10'"target" "s1"'#10) + EntityText('func_splinemover', 's1'));
  Assert.WillNotRaise(
    procedure
    begin
      Activate('t1');
    end);
end;

procedure TTestD3GameStoryClasses.DovrebbeDareIlVideo;
begin
  Load(EntityText('item_videocd', 'v1', '"video" "intro"'#10));
  Activate('v1');
  Assert.AreEqual('intro', string(FPlayer.Journal.Videos[0]));
  Assert.IsTrue(Find('v1').IsHidden);
end;

procedure TTestD3GameStoryClasses.NonDovrebbeCompletarePrimaDellObiettivo;
begin
  Load(EntityText('item_objectivecomplete', 'c1', SObjectiveKeys));
  Activate('c1');
  FRig.Frames(FRAMES_OF_THREE_SECONDS);
  WalkAway;
  FRig.Frames(FRAMES_OF_A_SECOND);
  Assert.IsTrue(Assigned(FRig.Game.FindEntity('c1')));
end;

procedure TTestD3GameStoryClasses.DovrebbeDareECompletareLObiettivo;
begin
  Load(EntityText('item_objective', 'o1', SObjectiveKeys) + EntityText('item_objectivecomplete', 'c1', SObjectiveKeys));
  Assert.IsTrue(Find('o1').IsHidden);
  Activate('o1');
  Assert.AreEqual(1, Integer(FPlayer.Journal.Objectives.Count));
  Assert.AreEqual('open it', string(FPlayer.Journal.Objectives[0].Text));
  Assert.AreEqual(SMapName, Copy(string(FPlayer.Journal.Objectives[0].Screenshot),
    Length(string(FPlayer.Journal.Objectives[0].Screenshot)) - Length('s/door.tga') + 1, Length(SMapName)));
  Activate('c1');
  Assert.AreEqual(0, Integer(FPlayer.Journal.Objectives.Count));
  FRig.Frames(FRAMES_OF_THREE_SECONDS);
  Assert.IsTrue(Assigned(FRig.Game.FindEntity('o1')), 'vicino');
  WalkAway;
  FRig.Frames(FRAMES_OF_A_SECOND);
  Assert.IsFalse(Assigned(FRig.Game.FindEntity('o1')), 'o1');
  Assert.IsFalse(Assigned(FRig.Game.FindEntity('c1')), 'c1');
end;

procedure TTestD3GameStoryClasses.DovrebbeTogliereLOggettoDallInventario;
begin
  Load(EntityText('item_remover', 'r1', '"remove" "key"'#10));
  FPlayer.GiveInventoryItem('key');
  Activate('r1');
  Assert.IsFalse(FPlayer.FindInventoryItem('key'));
end;

procedure TTestD3GameStoryClasses.DovrebbeGenerareSeparatoreESpline;
begin
  Load(EntityText('info_locationseparator', 'l1') + EntityText('func_splinemover', 's1'));
  Assert.IsTrue(Find('l1') is TD3LocationSeparator);
  Assert.IsTrue(Find('s1') is TD3SplinePath);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameStoryClasses);

end.
