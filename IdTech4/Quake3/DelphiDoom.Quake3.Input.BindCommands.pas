{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - bind, unbind, unbindall, bindlist           }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): Key_Bind_f,     }
{  Key_Unbind_f, Key_Unbindall_f, Key_Bindlist_f (cl_keys.c).                  }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.BindCommands;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.Client.Intf;

type
  /// <summary>
  ///   The commands that fill the table of the bindings (the one cgame reads too). One difference from the C: the
  ///   table does not tell a binding that was emptied from one that never was, so "bind x" after "unbind x" says
  ///   that the key is not bound (the C prints it as "")
  /// </summary>
  TQ3BindCommands = class
  strict private
    const
      // cmd[1024] less its final zero
      MAXIMUM_BINDING = 1023;
    var
      FArguments: IQ3CommandArguments;
      FKeys: IQ3HostKeys;
      FPrint: IQ3HostConsole;
    procedure Print(const AText: AnsiString);
    function KeyArgument(out AKey: Integer): Boolean;
    procedure Bind;
    procedure Unbind;
    procedure UnbindAll;
    procedure BindList;
  public
    /// <summary>EArgumentNilException if one is nil</summary>
    constructor Create(const AArguments: IQ3CommandArguments; const AKeys: IQ3HostKeys; const APrint: IQ3HostConsole);
    /// <summary>CL_InitKeyCommands. The object must live as long as the console of the registry</summary>
    procedure Register(const ACommands: IQ3CommandRegistry);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Q3Host.ClientKeys;

resourcestring
  SUsageUnbind = 'unbind <key> : remove commands from a key';
  SUsageBind = 'bind <key> [command] : attach a command to a key';
  SInvalidKey = '"%s" isn''t a valid key';
  SBound = '"%s" = "%s"';
  SNotBound = '"%s" is not bound';

{ TQ3BindCommands }

constructor TQ3BindCommands.Create(const AArguments: IQ3CommandArguments; const AKeys: IQ3HostKeys;
  const APrint: IQ3HostConsole);
begin
  inherited Create;
  if not Assigned(AArguments) then
    raise EArgumentNilException.Create('AArguments');
  if not Assigned(AKeys) then
    raise EArgumentNilException.Create('AKeys');
  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  FArguments := AArguments;
  FKeys := AKeys;
  FPrint := APrint;
end;

procedure TQ3BindCommands.Register(const ACommands: IQ3CommandRegistry);
begin
  if not Assigned(ACommands) then
    raise EArgumentNilException.Create('ACommands');
  ACommands.AddCommand('bind', Bind);
  ACommands.AddCommand('unbind', Unbind);
  ACommands.AddCommand('unbindall', UnbindAll);
  ACommands.AddCommand('bindlist', BindList);
end;

procedure TQ3BindCommands.Print(const AText: AnsiString);
begin
  FPrint.Print(AText + #10);
end;

// the key named by the first argument
function TQ3BindCommands.KeyArgument(out AKey: Integer): Boolean;
begin
  AKey := TQ3ClientKeys.StringToKeynum(FArguments.Argv(1));
  Result := AKey <> -1;
  if not Result then
    Print(AnsiString(Format(SInvalidKey, [string(FArguments.Argv(1))])));
end;

procedure TQ3BindCommands.Bind;
var
  LKey: Integer;
  LIndex: Integer;
  LText: AnsiString;
begin
  if FArguments.Count < 2 then
  begin
    Print(AnsiString(SUsageBind));
    Exit;
  end;
  if not KeyArgument(LKey) then
    Exit;
  if FArguments.Count = 2 then
  begin
    LText := FKeys.GetBinding(LKey);
    if LText <> '' then
      Print(AnsiString(Format(SBound, [string(FArguments.Argv(1)), string(LText)])))
    else
      Print(AnsiString(Format(SNotBound, [string(FArguments.Argv(1))])));
    Exit;
  end;
  // the rest of the line
  LText := '';
  for LIndex := 2 to FArguments.Count - 1 do
  begin
    LText := LText + FArguments.Argv(LIndex);
    if LIndex <> FArguments.Count - 1 then
      LText := LText + ' ';
  end;
  FKeys.SetBinding(LKey, Copy(LText, 1, MAXIMUM_BINDING));
end;

procedure TQ3BindCommands.Unbind;
var
  LKey: Integer;
begin
  if FArguments.Count <> 2 then
  begin
    Print(AnsiString(SUsageUnbind));
    Exit;
  end;
  if KeyArgument(LKey) then
    FKeys.SetBinding(LKey, '');
end;

procedure TQ3BindCommands.UnbindAll;
var
  LKey: Integer;
begin
  for LKey := 0 to High(Byte) do
    if FKeys.GetBinding(LKey) <> '' then
      FKeys.SetBinding(LKey, '');
end;

procedure TQ3BindCommands.BindList;
var
  LKey: Integer;
  LBinding: AnsiString;
begin
  for LKey := 0 to High(Byte) do
  begin
    LBinding := FKeys.GetBinding(LKey);
    if LBinding <> '' then
      Print(FKeys.KeynumToString(LKey) + ' "' + LBinding + '"');
  end;
end;

end.
