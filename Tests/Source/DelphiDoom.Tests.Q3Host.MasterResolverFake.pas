{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the resolver of the       }
{  masters (a fake with a table of names)                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.MasterResolverFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.Net.Q3.Types,
  DelphiDoom.Q3Host.MasterHeartbeat.Intf;

type
  /// <summary>A table of names; writes "resolve name" in the output as the stub of the oracle does</summary>
  TQ3FakeMasterResolver = class(TInterfacedObject, IQ3MasterResolver)
  strict private
    type
      TEntry = record
        Ok: Boolean;
        Address: TQ3NetAddress;
      end;
    var
      FOutput: TStrings;
      FTable: TDictionary<string, TEntry>;
  public
    /// <summary>The output is not owned</summary>
    constructor Create(const AOutput: TStrings);
    destructor Destroy; override;
    /// <summary>A name resolves to "a.b.c.d[:port]" (port 27960 when none) or, with "fail", to nothing</summary>
    procedure Define(const AName, ATarget: string);
    /// <inheritdoc/>
    function Resolve(const AName: AnsiString; out AAddress: TQ3NetAddress): Boolean;
  end;

implementation

constructor TQ3FakeMasterResolver.Create(const AOutput: TStrings);
begin
  inherited Create;
  FOutput := AOutput;
  FTable := TDictionary<string, TEntry>.Create;
end;

destructor TQ3FakeMasterResolver.Destroy;
begin
  FTable.Free;
  inherited Destroy;
end;

procedure TQ3FakeMasterResolver.Define(const AName, ATarget: string);
var
  LEntry: TEntry;
  LParts, LOctets: TArray<string>;
  LIndex, LPort: Integer;
begin
  LEntry := Default(TEntry);
  LEntry.Ok := ATarget <> 'fail';
  if LEntry.Ok then
  begin
    LParts := ATarget.Split([':']);
    LPort := 27960;
    if Length(LParts) > 1 then
      LPort := StrToInt(LParts[1]);
    LOctets := LParts[0].Split(['.']);
    LEntry.Address.AddressType := Ord(natIp);
    for LIndex := 0 to 3 do
      LEntry.Address.Ip[LIndex] := StrToInt(LOctets[LIndex]);
    LEntry.Address.Port := Swap(Word(LPort));
  end;
  FTable.AddOrSetValue(AName, LEntry);
end;

function TQ3FakeMasterResolver.Resolve(const AName: AnsiString; out AAddress: TQ3NetAddress): Boolean;
var
  LEntry: TEntry;
begin
  AAddress := Default(TQ3NetAddress);
  FOutput.Add('resolve ' + string(AName));
  Result := FTable.TryGetValue(string(AName), LEntry) and LEntry.Ok;
  if Result then
    AAddress := LEntry.Address;
end;

end.
