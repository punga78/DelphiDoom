{******************************************************************************}
{                                                                              }
{  DelphiDoom: configuration library - the writer of the lines                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Configuration.Writer;

{$I DelphiDoom.Configuration.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Configuration.Intf,
  DelphiDoom.Configuration.ConfigurationWriter.Intf;

type
  /// <summary>The lines of a configuration file, in the order they were added</summary>
  TConfigurationWriter = class(TInterfacedObject, IConfigurationWriter)
  private
    FLines: TList<string>;
  public
    /// <summary>
    /// Creates a writer whose first line is AHeader.
    /// </summary>
    constructor Create(const AHeader: string);
    destructor Destroy; override;
    /// <summary>
    /// Adds a blank line followed by "[AName]".
    /// </summary>
    procedure AddGroup(const AName: string);
    /// <summary>
    /// Adds the line "AName=AValue".
    /// </summary>
    procedure AddValue(const AName, AValue: string);
    /// <summary>
    /// Returns a copy of the lines collected so far, header first.
    /// </summary>
    function Lines: TArray<string>;
  end;

implementation

{ TConfigurationWriter }

constructor TConfigurationWriter.Create(const AHeader: string);
begin
  inherited Create;
  FLines := TList<string>.Create;
  FLines.Add(AHeader);
end;

destructor TConfigurationWriter.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TConfigurationWriter.AddGroup(const AName: string);
begin
  FLines.Add('');
  FLines.Add('[' + AName + ']');
end;

procedure TConfigurationWriter.AddValue(const AName, AValue: string);
begin
  FLines.Add(AName + '=' + AValue);
end;

function TConfigurationWriter.Lines: TArray<string>;
begin
  Result := FLines.ToArray;
end;

end.
