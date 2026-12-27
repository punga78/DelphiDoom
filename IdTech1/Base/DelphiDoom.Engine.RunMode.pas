{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the run mode read from the arguments of the process    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.RunMode;

{$I Doom32.inc}

interface

uses
  DelphiDoom.CommandLine.ProgramEnvironment.Intf,
  DelphiDoom.Engine.RunMode.Intf;

type
  /// <summary>
  ///   The run mode of the program, read once from the arguments of the process when it is made. The arguments
  ///   are the ones of the process and not the command line of the engine (M_InitArgv), because the start up
  ///   console and the window are made before the command line is read: so -nowindow counts only when it is
  ///   on the real command line, not in a response file (@file) or in the file of the default arguments
  /// </summary>
  TEngineRunMode = class(TInterfacedObject, IEngineRunMode)
  strict private
    FWindowless: Boolean;
  public
    const
      /// <summary>The option that runs the program without a window</summary>
      NO_WINDOW_OPTION = '-nowindow';
    /// <summary>Reads the arguments of AEnvironment (the argument 0, the program, is not looked at)</summary>
    /// <remarks>Raises EArgumentNilException if AEnvironment is nil</remarks>
    constructor Create(const AEnvironment: IProgramEnvironment);
    /// <summary>True when -nowindow (in any case) is one of the arguments</summary>
    function IsWindowless: Boolean;
  end;

implementation

uses
  System.SysUtils;

{ TEngineRunMode }

constructor TEngineRunMode.Create(const AEnvironment: IProgramEnvironment);
var
  LIndex: Integer;
begin
  inherited Create;
  if not Assigned(AEnvironment) then
    raise EArgumentNilException.Create('AEnvironment');
  for LIndex := 1 to AEnvironment.ArgumentCount do
    if SameText(AEnvironment.Argument(LIndex), NO_WINDOW_OPTION) then
    begin
      FWindowless := True;
      Break;
    end;
end;

function TEngineRunMode.IsWindowless: Boolean;
begin
  Result := FWindowless;
end;

end.
