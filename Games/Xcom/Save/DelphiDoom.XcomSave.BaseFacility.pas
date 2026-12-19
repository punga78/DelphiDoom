{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - a facility of a base (BaseFacility)   }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.BaseFacility;

{$I DelphiDoom.XcomSave.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader, DelphiDoom.XcomSave.Types,
  DelphiDoom.XcomSave.Rules.Intf, DelphiDoom.XcomSave.FacilityRule.Intf, DelphiDoom.XcomSave.NodeWriter;

type
  /// <summary>
  ///   Represents a facility built on a base: its place in the base grid and the days left to build it.
  ///   inUse (needs the base's totals) and the craft drawn in the hangar are not ported
  /// </summary>
  TXcomBaseFacility = class
  strict private
    FRules: IXcomFacilityRule;
    FX: Integer;
    FY: Integer;
    FBuildTime: Integer;
  public
    /// <param name="ARules">Required: nil is EXcomSaveException (a null pointer in the C++)</param>
    /// <summary>Creates a new base facility instance.</summary>
    constructor Create(const ARules: IXcomFacilityRule);
    /// <summary>Loads the base facility values from the given YAML node.</summary>
    procedure Load(const ANode: IYamlNode);
    /// <summary>Saves the base facility state to a YAML node.</summary>
    function Save: IYamlNode;
    /// <summary>Gets the rules.</summary>
    property Rules: IXcomFacilityRule read FRules;
    /// <summary>Gets or sets the x.</summary>
    property X: Integer read FX write FX;
    /// <summary>Gets or sets the y.</summary>
    property Y: Integer read FY write FY;
    /// <summary>Gets or sets the build time.</summary>
    property BuildTime: Integer read FBuildTime write FBuildTime;
    /// <summary>build: one day less to build</summary>
    procedure Build;
  end;

implementation

const
  SNoRules = 'Xcom: a base facility needs its rules';

{ TXcomBaseFacility }

constructor TXcomBaseFacility.Create(const ARules: IXcomFacilityRule);
begin
  inherited Create;
  if not Assigned(ARules) then
    raise EXcomSaveException.Create(SNoRules);
  FRules := ARules;
  FX := -1;
  FY := -1;
end;

procedure TXcomBaseFacility.Load(const ANode: IYamlNode);
begin
  FX := TXcomNodeReader.ReadInteger(ANode, 'x', FX);
  FY := TXcomNodeReader.ReadInteger(ANode, 'y', FY);
  FBuildTime := TXcomNodeReader.ReadInteger(ANode, 'buildTime', FBuildTime);
end;

function TXcomBaseFacility.Save: IYamlNode;
begin
  Result := TXcomNodeWriter.NewMap;
  TXcomNodeWriter.SetString(Result, 'type', FRules.FacilityType);
  TXcomNodeWriter.SetInteger(Result, 'x', FX);
  TXcomNodeWriter.SetInteger(Result, 'y', FY);
  if FBuildTime <> 0 then
    TXcomNodeWriter.SetInteger(Result, 'buildTime', FBuildTime);
end;

procedure TXcomBaseFacility.Build;
begin
  Dec(FBuildTime);
end;

end.
