{******************************************************************************}
{                                                                              }
{  DelphiDoom: Dehacked library - a patch                                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Dehacked.Patch;

interface

uses
  System.Generics.Collections, DelphiDoom.Dehacked.Section, DelphiDoom.Dehacked.Intf;

type
  /// <summary>The blocks of a patch, which owns them</summary>
  TDehackedPatch = class(TInterfacedObject, IDehackedPatch)
  private
    FSections: TObjectList<TDehackedSection>;
    FDoomVersion: Integer;
    FPatchFormat: Integer;
    FHasSignature: Boolean;
  public
    /// <summary>Creates an empty patch whose version and format are -1</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The patch owns the section</summary>
    procedure Add(ASection: TDehackedSection);
    /// <summary>Sets the values read from the header lines of the patch</summary>
    procedure SetHeader(ADoomVersion, APatchFormat: Integer; AHasSignature: Boolean);
    /// <summary>Number of blocks added so far</summary>
    function SectionCount: Integer;
    /// <summary>The block at AIndex, in the order of the file</summary>
    function Section(AIndex: Integer): TDehackedSection;
    /// <summary>Value of "Doom version", or -1 when the patch does not say</summary>
    function DoomVersion: Integer;
    /// <summary>Value of "Patch format", or -1 when the patch does not say</summary>
    function PatchFormat: Integer;
    /// <summary>True when the first line of the patch is the DeHackEd signature</summary>
    function HasSignature: Boolean;
  end;

implementation

{ TDehackedPatch }

constructor TDehackedPatch.Create;
begin
  inherited Create;
  FSections := TObjectList<TDehackedSection>.Create(True);
  FDoomVersion := -1;
  FPatchFormat := -1;
end;

destructor TDehackedPatch.Destroy;
begin
  FSections.Free;
  inherited Destroy;
end;

procedure TDehackedPatch.Add(ASection: TDehackedSection);
begin
  FSections.Add(ASection);
end;

procedure TDehackedPatch.SetHeader(ADoomVersion, APatchFormat: Integer; AHasSignature: Boolean);
begin
  FDoomVersion := ADoomVersion;
  FPatchFormat := APatchFormat;
  FHasSignature := AHasSignature;
end;

function TDehackedPatch.SectionCount: Integer;
begin
  Result := FSections.Count;
end;

function TDehackedPatch.Section(AIndex: Integer): TDehackedSection;
begin
  Result := FSections[AIndex];
end;

function TDehackedPatch.DoomVersion: Integer;
begin
  Result := FDoomVersion;
end;

function TDehackedPatch.PatchFormat: Integer;
begin
  Result := FPatchFormat;
end;

function TDehackedPatch.HasSignature: Boolean;
begin
  Result := FHasSignature;
end;

end.
