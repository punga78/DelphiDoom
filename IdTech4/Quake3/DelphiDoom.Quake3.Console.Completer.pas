{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - Tab on the line of the client console       }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  Field_CompleteCommand (common.c), called by Console_Key (cl_keys.c).        }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Console.Completer;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Console.Q3.Intf, DelphiDoom.Console.Q3.Field.Completer, DelphiDoom.Quake3.Console.Intf;

type
  /// <summary>
  ///   The completion of the console library on the line of the client console: the names of the commands and of the
  ///   variables of the console given. As in the C the line is tokenized with the arguments of that console
  /// </summary>
  TQ3ConsoleCompleter = class(TInterfacedObject, IQ3ConsoleCompleter)
  strict private
    FCompleter: TQ3FieldCompleter;
  public
    /// <summary>
    ///   ALog takes the list of the matches when there are more than one. EArgumentNilException if one of the four
    ///   is missing
    /// </summary>
    constructor Create(const AArguments: IQ3CommandArguments; const ACommands: IQ3CommandRegistry;
      const ACVars: IQ3CVarSystem; const ALog: IQ3ConsoleLog);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure Complete(var AState: TQ3ConsoleFieldState);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.Q3.Field.Types;

{ TQ3ConsoleCompleter }

constructor TQ3ConsoleCompleter.Create(const AArguments: IQ3CommandArguments; const ACommands: IQ3CommandRegistry;
  const ACVars: IQ3CVarSystem; const ALog: IQ3ConsoleLog);
begin
  inherited Create;
  if not Assigned(AArguments) then
    raise EArgumentNilException.Create('AArguments');
  if not Assigned(ACommands) then
    raise EArgumentNilException.Create('ACommands');
  if not Assigned(ACVars) then
    raise EArgumentNilException.Create('ACVars');
  if not Assigned(ALog) then
    raise EArgumentNilException.Create('ALog');
  FCompleter := TQ3FieldCompleter.Create(AArguments, ACommands, ACVars, ALog);
end;

destructor TQ3ConsoleCompleter.Destroy;
begin
  FCompleter.Free;
  inherited Destroy;
end;

procedure TQ3ConsoleCompleter.Complete(var AState: TQ3ConsoleFieldState);
var
  LField: TQ3EditField;
begin
  LField := Default(TQ3EditField);
  LField.Assign(AState.Text);
  LField.Cursor := AState.Cursor;
  FCompleter.Complete(LField);
  // the scroll is not of the completion: it stays
  AState.Text := LField.Text;
  AState.Cursor := LField.Cursor;
end;

end.
