{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - TGuiCvarSet, a table of console variables         }
{                                                                              }
{  The default implementation of IGuiCvars: names without distinction of       }
{  case, values as text, with the variables of the gui registered by           }
{  idWindow and idDeviceContext (gui_debug, gui_edit, gui_smallFontLimit,      }
{  gui_mediumFontLimit, r_skipGuiShaders, sys_lang) at their defaults.         }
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
unit DelphiDoom.Gui.Cvars;

interface

uses
  System.Generics.Collections, System.Generics.Defaults, DelphiDoom.Gui.Cvars.Intf;

type
  /// <summary>A table of console variables for the windows of a gui; a host with a real console implements IGuiCvars itself</summary>
  TGuiCvarSet = class(TInterfacedObject, IGuiCvars)
  strict private
    FValues: TDictionary<string, AnsiString>;
  public
    /// <summary>
    ///   Creates the table with the gui variables of idWindow and idDeviceContext registered at their
    ///   defaults (<c>gui_debug</c>, <c>gui_edit</c>, <c>gui_smallFontLimit</c>, <c>gui_mediumFontLimit</c>,
    ///   <c>r_skipGuiShaders</c>, <c>sys_lang</c>).
    /// </summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>idCVar construction: the variable exists with the default, and an existing one keeps its value</summary>
    procedure Register(const AName, AValue: AnsiString);
    /// <summary>Sets a value without any notification (a subclass that watches SetString does not see it)</summary>
    procedure SetQuiet(const AName, AValue: AnsiString);
    /// <summary>True if the name was registered or set; names are compared without distinction of case.</summary>
    function Exists(const AName: AnsiString): Boolean;
    /// <summary>The stored text of the variable, an empty string if it does not exist.</summary>
    function GetString(const AName: AnsiString): AnsiString;
    /// <summary>The value as the C <c>atoi</c> reads the stored text; 0 if the variable does not exist.</summary>
    function GetInteger(const AName: AnsiString): Integer;
    /// <summary>
    ///   The value as the C <c>atof</c> reads the stored text, narrowed to a single; 0 if the variable does
    ///   not exist.
    /// </summary>
    function GetFloat(const AName: AnsiString): Single;
    /// <summary>True if the integer value of the variable is not zero; false if it does not exist.</summary>
    function GetBool(const AName: AnsiString): Boolean;
    /// <summary>
    ///   Stores the text, creating the variable if it is new. Virtual: every other setter goes through it, so
    ///   a subclass that overrides it sees all the writes.
    /// </summary>
    procedure SetString(const AName, AValue: AnsiString); virtual;
    /// <summary>Stores the integer as decimal text through <c>SetString</c>.</summary>
    procedure SetInteger(const AName: AnsiString; const AValue: Integer);
    /// <summary>The value is text as printf("%f") writes it (six decimals)</summary>
    procedure SetFloat(const AName: AnsiString; const AValue: Single);
    /// <summary>Stores <c>'1'</c> or <c>'0'</c> through <c>SetString</c>.</summary>
    procedure SetBool(const AName: AnsiString; const AValue: Boolean);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdCNumbers;

constructor TGuiCvarSet.Create;
begin
  inherited Create;
  FValues := TDictionary<string, AnsiString>.Create(TIStringComparer.Ordinal);
  Register('gui_debug', '0');
  Register('gui_edit', '0');
  Register('gui_smallFontLimit', '0.30');
  Register('gui_mediumFontLimit', '0.60');
  Register('r_skipGuiShaders', '0');
  Register('sys_lang', 'english');
end;

destructor TGuiCvarSet.Destroy;
begin
  FValues.Free;
  inherited Destroy;
end;

procedure TGuiCvarSet.Register(const AName, AValue: AnsiString);
begin
  if not FValues.ContainsKey(string(AName)) then
    FValues.Add(string(AName), AValue);
end;

function TGuiCvarSet.Exists(const AName: AnsiString): Boolean;
begin
  Result := FValues.ContainsKey(string(AName));
end;

function TGuiCvarSet.GetString(const AName: AnsiString): AnsiString;
begin
  if not FValues.TryGetValue(string(AName), Result) then
    Result := '';
end;

function TGuiCvarSet.GetInteger(const AName: AnsiString): Integer;
begin
  Result := TIdCNumbers.Atoi(GetString(AName));
end;

function TGuiCvarSet.GetFloat(const AName: AnsiString): Single;
begin
  Result := TIdCNumbers.Atof(GetString(AName));
end;

function TGuiCvarSet.GetBool(const AName: AnsiString): Boolean;
begin
  Result := GetInteger(AName) <> 0;
end;

procedure TGuiCvarSet.SetQuiet(const AName, AValue: AnsiString);
begin
  FValues.AddOrSetValue(string(AName), AValue);
end;

procedure TGuiCvarSet.SetString(const AName, AValue: AnsiString);
begin
  SetQuiet(AName, AValue);
end;

procedure TGuiCvarSet.SetInteger(const AName: AnsiString; const AValue: Integer);
begin
  SetString(AName, AnsiString(IntToStr(AValue)));
end;

procedure TGuiCvarSet.SetFloat(const AName: AnsiString; const AValue: Single);
begin
  SetString(AName, AnsiString(Format('%.6f', [Double(AValue)], TFormatSettings.Invariant)));
end;

procedure TGuiCvarSet.SetBool(const AName: AnsiString; const AValue: Boolean);
begin
  if AValue then
    SetString(AName, '1')
  else
    SetString(AName, '0');
end;

end.
