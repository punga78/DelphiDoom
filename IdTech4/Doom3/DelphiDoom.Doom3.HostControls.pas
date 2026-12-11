{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the event loop and the warnings of    }
{  idCommon for the life cycle                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.HostControls;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Host.Common, DelphiDoom.D3Host.Lifecycle.Intf;

type
  /// <summary>Adapts the parts of <c>TD3CommonHost</c> that do not count references (not owned)</summary>
  TD3HostControls = class(TInterfacedObject, ID3EventLoopControl, ID3WarningControl)
  strict private
    FCommon: TD3CommonHost;
  public
    /// <summary>Over the parts of <c>idCommon</c></summary>
    constructor Create(const ACommon: TD3CommonHost);
    { ID3EventLoopControl }
    /// <summary><c>eventLoop->Init</c></summary>
    procedure Init;
    /// <summary><c>eventLoop->Shutdown</c></summary>
    procedure Shutdown;
    /// <summary><c>eventLoop->RunEventLoop</c></summary>
    function RunEventLoop(const ACommandExecution: Boolean): Integer;
    { ID3WarningControl }
    /// <summary><c>common->ClearWarnings</c></summary>
    procedure ClearWarnings(const AReason: AnsiString);
    /// <summary><c>common->PrintWarnings</c></summary>
    procedure PrintWarnings;
    /// <summary>Nothing: the lists die with the program</summary>
    procedure ClearCaptionAndErrors;
  end;

implementation

constructor TD3HostControls.Create(const ACommon: TD3CommonHost);
begin
  inherited Create;
  FCommon := ACommon;
end;

procedure TD3HostControls.Init;
begin
  FCommon.EventLoop.Init;
end;

procedure TD3HostControls.Shutdown;
begin
  FCommon.EventLoop.Shutdown;
end;

function TD3HostControls.RunEventLoop(const ACommandExecution: Boolean): Integer;
begin
  Result := FCommon.EventLoop.RunEventLoop(ACommandExecution);
end;

procedure TD3HostControls.ClearWarnings(const AReason: AnsiString);
begin
  FCommon.Diagnostics.ClearWarnings(AReason);
end;

procedure TD3HostControls.PrintWarnings;
begin
  FCommon.Diagnostics.PrintWarnings;
end;

procedure TD3HostControls.ClearCaptionAndErrors;
begin
  // the list of the errors dies with the program
end;

end.
