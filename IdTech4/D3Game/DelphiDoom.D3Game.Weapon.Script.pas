{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script states of idWeapon             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Weapon.cpp (idWeapon::SetState,          }
{  UpdateScript, ConstructScriptObject, DeconstructScriptObject, the idScriptBool }
{  variables WEAPON_* and the state part of Event_WeaponState).                }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Weapon.Script;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ActorScripts.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveGame.Intf;

const
  /// <summary>The boolean of the script object that the player sets while the attack button is down</summary>
  D3_WEAPON_ATTACK = 'WEAPON_ATTACK';
  /// <summary>Set by idWeapon::Reload, cleared after every update of the script</summary>
  D3_WEAPON_RELOAD = 'WEAPON_RELOAD';
  /// <summary>Set by idWeapon::Raise, cleared by weaponReady and weaponOutOfAmmo</summary>
  D3_WEAPON_RAISEWEAPON = 'WEAPON_RAISEWEAPON';
  /// <summary>Set by idWeapon::PutAway, cleared by weaponHolstered and weaponRising</summary>
  D3_WEAPON_LOWERWEAPON = 'WEAPON_LOWERWEAPON';
  /// <summary>The booleans of the network game, cleared with the others</summary>
  D3_WEAPON_NETRELOAD = 'WEAPON_NETRELOAD';
  D3_WEAPON_NETENDRELOAD = 'WEAPON_NETENDRELOAD';
  D3_WEAPON_NETFIRING = 'WEAPON_NETFIRING';

type
  /// <summary>
  ///   The thread of the script object of a weapon and its states: the object is linked when the weapon reads its
  ///   def, the constructor runs at once, then every frame the state that <c>weaponState</c> asked for is entered
  ///   and the thread runs (up to ten more state changes).
  /// </summary>
  TD3WeaponScript = class
  strict private
    FScripts: ID3ActorScripts;
    FWorld: ID3EntityWorld;
    FEntityNumber: Integer;
    FThread: ID3ScriptThread;
    FLinked: Boolean;
    FState: AnsiString;
    FIdealState: AnsiString;
    FBlendFrames: Integer;
    FFiring: Boolean;
    procedure CheckFunction(const AName: AnsiString);
  public
    /// <summary>
    ///   idWeapon::Spawn: the thread of the weapon of that entity number (manual control and manual delete); nil
    ///   scripts give a weapon with no script, which never links
    /// </summary>
    constructor Create(const AScripts: ID3ActorScripts; const AWorld: ID3EntityWorld; const AEntityNumber: Integer);
    /// <summary>The thread goes</summary>
    destructor Destroy; override;
    /// <summary>
    ///   idWeapon::ConstructScriptObject: the thread ends, the data of the object is cleared and <c>init</c> runs now.
    ///   An error if the object has no constructor.
    /// </summary>
    procedure Construct;
    /// <summary>
    ///   idWeapon::DeconstructScriptObject: nothing while the map goes; else the thread ends, <c>destroy</c> runs (if
    ///   the object has one) and the data of the object is cleared
    /// </summary>
    procedure Deconstruct(const AShuttingDown: Boolean);
    /// <summary>The WEAPON_* booleans are linked to the object (isLinked)</summary>
    procedure Link;
    /// <summary>idWeapon::Clear: no state, no ideal state, nothing linked</summary>
    procedure Unlink;
    /// <summary>
    ///   idWeapon::SetState: the thread calls the function of the object now (an error if it has none), the state is
    ///   that one and there is no ideal state any more; nothing when nothing is linked
    /// </summary>
    procedure SetState(const AName: AnsiString; const ABlendFrames: Integer);
    /// <summary>
    ///   idWeapon::Event_WeaponState: the state to enter at the next round (an error if the object has no such
    ///   function); the thread stops after the running event
    /// </summary>
    procedure RequestState(const AName: AnsiString; const ABlendFrames: Integer);
    /// <summary>
    ///   idWeapon::UpdateScript: the ideal state, then the thread up to ten more times while it is done or a state is
    ///   asked for; WEAPON_RELOAD goes back to false
    /// </summary>
    procedure Update;
    /// <summary>idThread::Execute of the thread of the weapon; true when it is done</summary>
    function Execute: Boolean;
    /// <summary>A WEAPON_* boolean of the object; false when nothing is linked</summary>
    function GetBoolean(const AName: AnsiString): Boolean;
    /// <summary>Writes a WEAPON_* boolean of the object; nothing when nothing is linked</summary>
    procedure SetBoolean(const AName: AnsiString; const AValue: Boolean);
    /// <summary>Whether the object has a function of that name</summary>
    function HasFunction(const AName: AnsiString): Boolean;
    /// <summary>isLinked</summary>
    property Linked: Boolean read FLinked;
    /// <summary>The name of the running state; empty before the first one</summary>
    property State: AnsiString read FState;
    /// <summary>idealState</summary>
    property IdealState: AnsiString read FIdealState;
    /// <summary>
    ///   The script part of idWeapon::Save: the thread (its place in the list of the threads of the machine), isLinked,
    ///   the state, the ideal state, the blend frames, the firing flag
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>
    ///   The restore of <c>SaveTo</c> after the restore of the machine: the thread is the one of the save at that place
    /// </summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>animBlendFrames</summary>
    property BlendFrames: Integer read FBlendFrames write FBlendFrames;
    /// <summary>isFiring: the last state asked for is <c>Fire</c></summary>
    property Firing: Boolean read FFiring;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.Strings, DelphiDoom.D3Game.SavedScriptThread.Intf;

const
  SSaveThread: AnsiString = 'idWeapon::Restore: the thread of the weapon is not the one of the save';
  SConstructor = 'init';
  SDestructor = 'destroy';
  SFireState = 'Fire';
  // count = 10 of idWeapon::UpdateScript
  STATE_CHANGES_PER_UPDATE = 10;

  SMissingFunction = 'Can''t find function ''%s'' in object ''%s''';
  SMissingConstructor = 'Missing constructor on ''%s'' for weapon';

constructor TD3WeaponScript.Create(const AScripts: ID3ActorScripts; const AWorld: ID3EntityWorld;
  const AEntityNumber: Integer);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  FScripts := AScripts;
  FWorld := AWorld;
  FEntityNumber := AEntityNumber;
  if Assigned(FScripts) then
    FThread := FScripts.CreateThread('');
end;

destructor TD3WeaponScript.Destroy;
begin
  FThread := nil;
  inherited Destroy;
end;

procedure TD3WeaponScript.CheckFunction(const AName: AnsiString);
begin
  if not HasFunction(AName) then
    FWorld.Error(AnsiString(Format(SMissingFunction, [string(AName), string(FScripts.GetTypeName(FEntityNumber))])));
end;

function TD3WeaponScript.HasFunction(const AName: AnsiString): Boolean;
begin
  Result := Assigned(FScripts) and FScripts.HasFunction(FEntityNumber, AName);
end;

procedure TD3WeaponScript.Construct;
begin
  if not Assigned(FThread) then
    Exit;
  FThread.EndThread;
  if not HasFunction(SConstructor) then
    FWorld.Error(AnsiString(Format(SMissingConstructor, [string(FScripts.GetTypeName(FEntityNumber))])));
  // init the script object's data
  FScripts.ClearObject(FEntityNumber);
  FThread.CallFunction(FEntityNumber, SConstructor);
  FThread.Execute;
end;

procedure TD3WeaponScript.Deconstruct(const AShuttingDown: Boolean);
begin
  if not Assigned(FThread) then
    Exit;
  // don't bother calling the script object's destructor on map shutdown
  if AShuttingDown then
    Exit;
  FThread.EndThread;
  if HasFunction(SDestructor) then
  begin
    // start a thread that will run immediately and end
    FThread.CallFunction(FEntityNumber, SDestructor);
    FThread.Execute;
    FThread.EndThread;
  end;
  // clear out the object's memory
  FScripts.ClearObject(FEntityNumber);
end;

procedure TD3WeaponScript.Link;
begin
  FLinked := Assigned(FThread);
end;

procedure TD3WeaponScript.Unlink;
begin
  FLinked := False;
  FState := '';
  FIdealState := '';
  FBlendFrames := 0;
  FFiring := False;
end;

procedure TD3WeaponScript.SetState(const AName: AnsiString; const ABlendFrames: Integer);
begin
  if not FLinked then
    Exit;
  CheckFunction(AName);
  FThread.CallFunction(FEntityNumber, AName);
  FState := AName;
  FBlendFrames := ABlendFrames;
  FIdealState := '';
end;

procedure TD3WeaponScript.RequestState(const AName: AnsiString; const ABlendFrames: Integer);
begin
  CheckFunction(AName);
  FIdealState := AName;
  FFiring := TIdStrings.Icmp(FIdealState, SFireState) = 0;
  FBlendFrames := ABlendFrames;
  if Assigned(FThread) then
    FThread.DoneProcessing;
end;

procedure TD3WeaponScript.Update;
var
  LCount: Integer;
  LGoOn: Boolean;
begin
  if not FLinked then
    Exit;
  if Length(FIdealState) > 0 then
    SetState(FIdealState, FBlendFrames);

  // update script state, which may call Event_LaunchProjectiles, among other things
  LCount := STATE_CHANGES_PER_UPDATE;
  repeat
    // ( thread->Execute() || idealState.Length() ) && count--
    LGoOn := FThread.Execute or (Length(FIdealState) > 0);
    if LGoOn then
    begin
      LGoOn := LCount <> 0;
      Dec(LCount);
    end;
    // happens for weapons with no clip (like grenades)
    if LGoOn and (Length(FIdealState) > 0) then
      SetState(FIdealState, FBlendFrames);
  until not LGoOn;

  SetBoolean(D3_WEAPON_RELOAD, False);
end;

function TD3WeaponScript.Execute: Boolean;
begin
  Result := Assigned(FThread) and FThread.Execute;
end;

procedure TD3WeaponScript.SaveTo(const ASave: ID3SaveGame);
var
  LSaved: ID3SavedScriptThread;
  LIndex: Integer;
begin
  // idSaveGame::WriteObject( thread ): its place in the list of the threads that the machine saves
  LIndex := -1;
  if Supports(FThread, ID3SavedScriptThread, LSaved) then
    LIndex := LSaved.GetThreadIndex;
  ASave.WriteInt(LIndex);
  ASave.WriteBool(FLinked);
  ASave.WriteString(FState);
  ASave.WriteString(FIdealState);
  ASave.WriteInt(FBlendFrames);
  ASave.WriteBool(FFiring);
end;

procedure TD3WeaponScript.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LSaved: ID3SavedScriptThread;
  LIndex: Integer;
begin
  // the restore of the machine freed the thread of the spawn: the weapon takes the one of the save
  LIndex := ARestore.ReadInt;
  if Supports(FThread, ID3SavedScriptThread, LSaved) <> (LIndex >= 0) then
    ARestore.Error(SSaveThread);
  if Assigned(LSaved) then
  begin
    try
      LSaved.RebindThread(LIndex);
    except
      on E: EArgumentException do
        ARestore.Error(AnsiString(E.Message));
    end;
  end;
  FLinked := ARestore.ReadBool;
  FState := ARestore.ReadString;
  FIdealState := ARestore.ReadString;
  FBlendFrames := ARestore.ReadInt;
  FFiring := ARestore.ReadBool;
end;

function TD3WeaponScript.GetBoolean(const AName: AnsiString): Boolean;
begin
  Result := FLinked and FScripts.GetBoolean(FEntityNumber, AName);
end;

procedure TD3WeaponScript.SetBoolean(const AName: AnsiString; const AValue: Boolean);
begin
  if FLinked then
    FScripts.SetBoolean(FEntityNumber, AName, AValue);
end;

end.
