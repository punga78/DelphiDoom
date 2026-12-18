{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - directive that runs a procedure                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Scanner.Directive.Flag;

{$I DelphiDoom.Scanner.inc}

interface

uses
  System.SysUtils, DelphiDoom.Scanner.Preprocessor.Intf,
  DelphiDoom.Scanner.ScriptDirective.Intf;

type
  /// <summary>A directive made of one line that is exactly one of some words: it runs a procedure (VANILLA_DEMO_OFF)</summary>
  TFlagDirective = class(TInterfacedObject, IScriptDirective)
  private
    FWords: TArray<string>;
    FAction: TProc;
  public
    /// <summary>
    /// Creates the directive.
    /// </summary>
    /// <param name="AWords">The whole lines (in upper case) that trigger the directive.</param>
    /// <param name="AAction">Procedure run when a line matches; may be nil.</param>
    constructor Create(const AWords: TArray<string>; const AAction: TProc);
    /// <summary>
    /// Compares the whole line with each word; on a match runs the action.
    /// </summary>
    /// <returns>True if the line equals one of the words, False otherwise.</returns>
    function Execute(const AUpperLine: string): Boolean;
  end;

implementation

{ TFlagDirective }

constructor TFlagDirective.Create(const AWords: TArray<string>; const AAction: TProc);
begin
  inherited Create;
  FWords := AWords;
  FAction := AAction;
end;

function TFlagDirective.Execute(const AUpperLine: string): Boolean;
var
  LWord: string;
begin
  for LWord in FWords do
    if AUpperLine = LWord then
    begin
      if Assigned(FAction) then
        FAction();
      Exit(True);
    end;
  Result := False;
end;

end.
