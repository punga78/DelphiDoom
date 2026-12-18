{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the providers of constants, one after the other   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.Constants.Chain;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.ScriptHost.Constants.Intf,
  DelphiDoom.ScriptHost.ScriptConstantTable.Intf;

type
  /// <summary>A provider that asks other providers, in the order they were given</summary>
  TScriptConstantChain = class(TInterfacedObject, IScriptConstantProvider)
  strict private
    FProviders: TList<IScriptConstantProvider>;
  public
    /// <summary>
    /// Creates a chain of providers, kept in the order given.
    /// </summary>
    /// <param name="AProviders">Providers to ask in order; a nil one raises EArgumentNilException.</param>
    constructor Create(const AProviders: array of IScriptConstantProvider);
    destructor Destroy; override;
    /// <summary>
    /// Asks each provider in turn to write its constants into the table.
    /// </summary>
    procedure Describe(const ATable: IScriptConstantTable);
  end;

implementation

uses
  System.SysUtils;

{ TScriptConstantChain }

constructor TScriptConstantChain.Create(const AProviders: array of IScriptConstantProvider);
var
  LProvider: IScriptConstantProvider;
begin
  inherited Create;
  FProviders := TList<IScriptConstantProvider>.Create;
  for LProvider in AProviders do
  begin
    if not Assigned(LProvider) then
      raise EArgumentNilException.Create('AProviders');
    FProviders.Add(LProvider);
  end;
end;

destructor TScriptConstantChain.Destroy;
begin
  FProviders.Free;
  inherited Destroy;
end;

procedure TScriptConstantChain.Describe(const ATable: IScriptConstantTable);
var
  LProvider: IScriptConstantProvider;
begin
  for LProvider in FProviders do
    LProvider.Describe(ATable);
end;

end.
