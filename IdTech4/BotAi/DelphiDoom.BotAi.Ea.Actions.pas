{******************************************************************************}
{                                                                              }
{  DelphiDoom: bot AI - TBotElementaryActions, the elementary actions          }
{                                                                              }
{  Port of Quake III Arena (id Software, GPL v2 or later): code\botlib\        }
{  be_ea.c. Based on the Quake III Arena GPL Source Code (id Software).        }
{  Copyright (C) 1999-2005 Id Software, Inc.                                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.BotAi.Ea.Actions;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.MathCore.Types, DelphiDoom.BotAi.Import.Intf, DelphiDoom.BotAi.Ea.Types, DelphiDoom.BotAi.Ea.Intf;

type
  /// <summary>
  ///   <c>botinputs</c> (one bot_input_t for each client, made by EA_Setup) is a field. The original does not check
  ///   the client number; here a number outside the table is an <c>EBotAiException</c> (the original writes outside
  ///   its memory). <c>EA_EndRegular</c> is empty in the original and is not ported.
  /// </summary>
  TBotElementaryActions = class(TInterfacedObject, IBotElementaryActions)
  strict private
    FImport: IBotImport;
    FInputs: TArray<TBotInput>;
    procedure CheckClient(const AClient: Integer);
  public
    /// <summary>EA_Setup: the inputs of AMaxClients clients, all zero</summary>
    constructor Create(const AImport: IBotImport; const AMaxClients: Integer);
    /// <summary>EA_Say: sends the command "say text" for the client through botimport.Command.</summary>
    procedure Say(const AClient: Integer; const AText: AnsiString);
    /// <summary>EA_SayTeam: sends the command "say_team text" for the client.</summary>
    procedure SayTeam(const AClient: Integer; const AText: AnsiString);
    /// <summary>
    ///   EA_Tell: sends the command "tell client, text" for the client; AClientTo is the number of the
    ///   receiver.
    /// </summary>
    procedure Tell(const AClient, AClientTo: Integer; const AText: AnsiString);
    /// <summary>EA_UseItem: sends the command "use item" for the client.</summary>
    procedure UseItem(const AClient: Integer; const AItem: AnsiString);
    /// <summary>EA_DropItem: sends the command "drop item" for the client.</summary>
    procedure DropItem(const AClient: Integer; const AItem: AnsiString);
    /// <summary>EA_UseInv: sends the command "invuse inv" for the client.</summary>
    procedure UseInv(const AClient: Integer; const AInventory: AnsiString);
    /// <summary>EA_DropInv: sends the command "invdrop inv" for the client.</summary>
    procedure DropInv(const AClient: Integer; const AInventory: AnsiString);
    /// <summary>EA_Command: sends any command line for the client through botimport.Command.</summary>
    procedure Command(const AClient: Integer; const ACommand: AnsiString);
    /// <summary>EA_Gesture: sets ACTION_GESTURE in the input of the client.</summary>
    procedure Gesture(const AClient: Integer);
    /// <summary>EA_SelectWeapon: stores the weapon number in the input of the client.</summary>
    procedure SelectWeapon(const AClient, AWeapon: Integer);
    /// <summary>EA_Attack: sets ACTION_ATTACK in the input of the client.</summary>
    procedure Attack(const AClient: Integer);
    /// <summary>EA_Talk: sets ACTION_TALK in the input of the client.</summary>
    procedure Talk(const AClient: Integer);
    /// <summary>EA_Use: sets ACTION_USE in the input of the client.</summary>
    procedure Use(const AClient: Integer);
    /// <summary>EA_Respawn: sets ACTION_RESPAWN in the input of the client.</summary>
    procedure Respawn(const AClient: Integer);
    /// <summary>
    ///   EA_Jump: sets ACTION_JUMP, or clears it if the client jumped in the last frame (the key must be
    ///   released).
    /// </summary>
    procedure Jump(const AClient: Integer);
    /// <summary>EA_DelayedJump: like Jump, with ACTION_DELAYEDJUMP.</summary>
    procedure DelayedJump(const AClient: Integer);
    /// <summary>EA_Crouch: sets ACTION_CROUCH in the input of the client.</summary>
    procedure Crouch(const AClient: Integer);
    /// <summary>EA_Walk: sets ACTION_WALK in the input of the client.</summary>
    procedure Walk(const AClient: Integer);
    /// <summary>EA_Action: adds the action flags to the input of the client.</summary>
    procedure Action(const AClient, AAction: Integer);
    /// <summary>EA_MoveUp: sets ACTION_MOVEUP in the input of the client.</summary>
    procedure MoveUp(const AClient: Integer);
    /// <summary>EA_MoveDown: sets ACTION_MOVEDOWN in the input of the client.</summary>
    procedure MoveDown(const AClient: Integer);
    /// <summary>EA_MoveForward: sets ACTION_MOVEFORWARD in the input of the client.</summary>
    procedure MoveForward(const AClient: Integer);
    /// <summary>EA_MoveBack: sets ACTION_MOVEBACK in the input of the client.</summary>
    procedure MoveBack(const AClient: Integer);
    /// <summary>EA_MoveLeft: sets ACTION_MOVELEFT in the input of the client.</summary>
    procedure MoveLeft(const AClient: Integer);
    /// <summary>EA_MoveRight: sets ACTION_MOVERIGHT in the input of the client.</summary>
    procedure MoveRight(const AClient: Integer);
    /// <summary>
    ///   EA_Move: stores the direction and the speed, limited to plus or minus MAX_USERMOVE, in the input
    ///   of the client.
    /// </summary>
    procedure Move(const AClient: Integer; const ADir: TVec3; const ASpeed: Single);
    /// <summary>EA_View: stores the view angles in the input of the client.</summary>
    procedure View(const AClient: Integer; const AViewAngles: TVec3);
    /// <summary>EA_GetInput: sets the think time and returns a copy of the input of the client.</summary>
    function GetInput(const AClient: Integer; const AThinkTime: Single): TBotInput;
    /// <summary>
    ///   EA_ResetInput: clears the input of the client for the next frame; only ACTION_JUMPEDLASTFRAME is
    ///   kept, if it jumped.
    /// </summary>
    procedure ResetInput(const AClient: Integer);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.BotAi.Exceptions, DelphiDoom.BotAi.Text.CFormat;

resourcestring
  SClientOutOfRange = 'The elementary actions have no input for the client %d';

{ TBotElementaryActions }

constructor TBotElementaryActions.Create(const AImport: IBotImport; const AMaxClients: Integer);
begin
  inherited Create;
  FImport := AImport;
  if AMaxClients > 0 then
    SetLength(FInputs, AMaxClients);
end;

procedure TBotElementaryActions.CheckClient(const AClient: Integer);
begin
  if (AClient < 0) or (AClient >= Length(FInputs)) then
    raise EBotAiException.CreateFmt(SClientOutOfRange, [AClient]);
end;

procedure TBotElementaryActions.Say(const AClient: Integer; const AText: AnsiString);
begin
  FImport.Command(AClient, 'say ' + AText);
end;

procedure TBotElementaryActions.SayTeam(const AClient: Integer; const AText: AnsiString);
begin
  FImport.Command(AClient, 'say_team ' + AText);
end;

procedure TBotElementaryActions.Tell(const AClient, AClientTo: Integer; const AText: AnsiString);
begin
  FImport.Command(AClient, 'tell ' + TBotCFormat.Int(AClientTo) + ', ' + AText);
end;

procedure TBotElementaryActions.UseItem(const AClient: Integer; const AItem: AnsiString);
begin
  FImport.Command(AClient, 'use ' + AItem);
end;

procedure TBotElementaryActions.DropItem(const AClient: Integer; const AItem: AnsiString);
begin
  FImport.Command(AClient, 'drop ' + AItem);
end;

procedure TBotElementaryActions.UseInv(const AClient: Integer; const AInventory: AnsiString);
begin
  FImport.Command(AClient, 'invuse ' + AInventory);
end;

procedure TBotElementaryActions.DropInv(const AClient: Integer; const AInventory: AnsiString);
begin
  FImport.Command(AClient, 'invdrop ' + AInventory);
end;

procedure TBotElementaryActions.Command(const AClient: Integer; const ACommand: AnsiString);
begin
  FImport.Command(AClient, ACommand);
end;

procedure TBotElementaryActions.Gesture(const AClient: Integer);
begin
  Action(AClient, ACTION_GESTURE);
end;

procedure TBotElementaryActions.SelectWeapon(const AClient, AWeapon: Integer);
begin
  CheckClient(AClient);
  FInputs[AClient].Weapon := AWeapon;
end;

procedure TBotElementaryActions.Attack(const AClient: Integer);
begin
  Action(AClient, ACTION_ATTACK);
end;

procedure TBotElementaryActions.Talk(const AClient: Integer);
begin
  Action(AClient, ACTION_TALK);
end;

procedure TBotElementaryActions.Use(const AClient: Integer);
begin
  Action(AClient, ACTION_USE);
end;

procedure TBotElementaryActions.Respawn(const AClient: Integer);
begin
  Action(AClient, ACTION_RESPAWN);
end;

procedure TBotElementaryActions.Jump(const AClient: Integer);
begin
  CheckClient(AClient);
  if (FInputs[AClient].ActionFlags and ACTION_JUMPEDLASTFRAME) <> 0 then
    FInputs[AClient].ActionFlags := FInputs[AClient].ActionFlags and not ACTION_JUMP
  else
    FInputs[AClient].ActionFlags := FInputs[AClient].ActionFlags or ACTION_JUMP;
end;

procedure TBotElementaryActions.DelayedJump(const AClient: Integer);
begin
  CheckClient(AClient);
  if (FInputs[AClient].ActionFlags and ACTION_JUMPEDLASTFRAME) <> 0 then
    FInputs[AClient].ActionFlags := FInputs[AClient].ActionFlags and not ACTION_DELAYEDJUMP
  else
    FInputs[AClient].ActionFlags := FInputs[AClient].ActionFlags or ACTION_DELAYEDJUMP;
end;

procedure TBotElementaryActions.Crouch(const AClient: Integer);
begin
  Action(AClient, ACTION_CROUCH);
end;

procedure TBotElementaryActions.Walk(const AClient: Integer);
begin
  Action(AClient, ACTION_WALK);
end;

procedure TBotElementaryActions.Action(const AClient, AAction: Integer);
begin
  CheckClient(AClient);
  FInputs[AClient].ActionFlags := FInputs[AClient].ActionFlags or AAction;
end;

procedure TBotElementaryActions.MoveUp(const AClient: Integer);
begin
  Action(AClient, ACTION_MOVEUP);
end;

procedure TBotElementaryActions.MoveDown(const AClient: Integer);
begin
  Action(AClient, ACTION_MOVEDOWN);
end;

procedure TBotElementaryActions.MoveForward(const AClient: Integer);
begin
  Action(AClient, ACTION_MOVEFORWARD);
end;

procedure TBotElementaryActions.MoveBack(const AClient: Integer);
begin
  Action(AClient, ACTION_MOVEBACK);
end;

procedure TBotElementaryActions.MoveLeft(const AClient: Integer);
begin
  Action(AClient, ACTION_MOVELEFT);
end;

procedure TBotElementaryActions.MoveRight(const AClient: Integer);
begin
  Action(AClient, ACTION_MOVERIGHT);
end;

procedure TBotElementaryActions.Move(const AClient: Integer; const ADir: TVec3; const ASpeed: Single);
var
  LSpeed: Single;
begin
  CheckClient(AClient);
  FInputs[AClient].Dir := ADir;
  // cap speed
  LSpeed := ASpeed;
  if LSpeed > MAX_USERMOVE then
    LSpeed := MAX_USERMOVE
  else if LSpeed < -MAX_USERMOVE then
    LSpeed := -MAX_USERMOVE;
  FInputs[AClient].Speed := LSpeed;
end;

procedure TBotElementaryActions.View(const AClient: Integer; const AViewAngles: TVec3);
begin
  CheckClient(AClient);
  FInputs[AClient].ViewAngles := AViewAngles;
end;

function TBotElementaryActions.GetInput(const AClient: Integer; const AThinkTime: Single): TBotInput;
begin
  CheckClient(AClient);
  FInputs[AClient].ThinkTime := AThinkTime;
  Result := FInputs[AClient];
end;

procedure TBotElementaryActions.ResetInput(const AClient: Integer);
var
  LJumped: Boolean;
begin
  CheckClient(AClient);
  FInputs[AClient].ActionFlags := FInputs[AClient].ActionFlags and not ACTION_JUMPEDLASTFRAME;
  FInputs[AClient].ThinkTime := 0;
  FInputs[AClient].Dir[0] := 0;
  FInputs[AClient].Dir[1] := 0;
  FInputs[AClient].Dir[2] := 0;
  FInputs[AClient].Speed := 0;
  LJumped := (FInputs[AClient].ActionFlags and ACTION_JUMP) <> 0;
  FInputs[AClient].ActionFlags := 0;
  if LJumped then
    FInputs[AClient].ActionFlags := FInputs[AClient].ActionFlags or ACTION_JUMPEDLASTFRAME;
end;

end.
