{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - a simulation that shows its events on   }
{  the geoscape that receives it Derived from OpenXcom (the OpenXcom           }
{  Developers), available under the GNU General Public License, version 3 or   }
{  (at your option) any later version; see Games\Xcom\Formats\README.md for    }
{  the license of this unit                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.PopupSimulation;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomStrategy.Simulation.Intf, DelphiDoom.XcomGeoscape.Control.Intf,
  DelphiDoom.XcomGeoscape.GeoscapeAware.Intf,
  DelphiDoom.XcomGeoscape.Events.Intf, DelphiDoom.XcomEngine.State;

type
  /// <summary>
  ///   Decorates the simulation of the strategy with the popups: the geoscape that is given this simulation attaches
  ///   itself to it, and the events that the inner simulation reports are shown on that geoscape
  /// </summary>
  TXcomPopupSimulation = class(TInterfacedObject, IXcomGeoscapeSimulation, IXcomGeoscapeAware,
    IXcomGeoSummarySource)
  strict private
    FInner: IXcomGeoscapeSimulation;
    FEvents: IXcomGeoscapeAware;
  public
    /// <summary>The decorator of a simulation and of its listener</summary>
    /// <param name="AInner">The simulation that does the work</param>
    /// <param name="AEvents">The listener that the inner simulation reports to (it is the one that opens the popups)</param>
    constructor Create(const AInner: IXcomGeoscapeSimulation; const AEvents: IXcomGeoscapeAware);
    /// <summary>Attaches the listener to the geoscape that shows its popups</summary>
    procedure AttachGeoscape(const AControl: IXcomGeoscapeControl);
    /// <summary>The screen of the summary of the events, when the listener keeps one; else nil</summary>
    function SummaryFor(AKey: Integer): TXcomState;
    /// <summary>IXcomGeoscapeSimulation.Time5Seconds of the inner simulation</summary>
    procedure Time5Seconds;
    /// <summary>IXcomGeoscapeSimulation.Time10Minutes of the inner simulation</summary>
    procedure Time10Minutes;
    /// <summary>IXcomGeoscapeSimulation.Time30Minutes of the inner simulation</summary>
    procedure Time30Minutes;
    /// <summary>IXcomGeoscapeSimulation.Time1Hour of the inner simulation</summary>
    procedure Time1Hour;
    /// <summary>IXcomGeoscapeSimulation.Time1Day of the inner simulation</summary>
    procedure Time1Day;
    /// <summary>IXcomGeoscapeSimulation.Time1Month of the inner simulation</summary>
    procedure Time1Month;
    /// <summary>IXcomGeoscapeSimulation.StartFirstMonth of the inner simulation</summary>
    procedure StartFirstMonth;
  end;

implementation

{ TXcomPopupSimulation }

constructor TXcomPopupSimulation.Create(const AInner: IXcomGeoscapeSimulation; const AEvents: IXcomGeoscapeAware);
begin
  inherited Create;
  FInner := AInner;
  FEvents := AEvents;
end;

procedure TXcomPopupSimulation.AttachGeoscape(const AControl: IXcomGeoscapeControl);
begin
  FEvents.AttachGeoscape(AControl);
end;

function TXcomPopupSimulation.SummaryFor(AKey: Integer): TXcomState;
var
  LSource: IXcomGeoSummarySource;
begin
  if Supports(FEvents, IXcomGeoSummarySource, LSource) then
    Result := LSource.SummaryFor(AKey)
  else
    Result := nil;
end;

procedure TXcomPopupSimulation.Time5Seconds;
begin
  FInner.Time5Seconds;
end;

procedure TXcomPopupSimulation.Time10Minutes;
begin
  FInner.Time10Minutes;
end;

procedure TXcomPopupSimulation.Time30Minutes;
begin
  FInner.Time30Minutes;
end;

procedure TXcomPopupSimulation.Time1Hour;
begin
  FInner.Time1Hour;
end;

procedure TXcomPopupSimulation.Time1Day;
begin
  FInner.Time1Day;
end;

procedure TXcomPopupSimulation.Time1Month;
begin
  FInner.Time1Month;
end;

procedure TXcomPopupSimulation.StartFirstMonth;
begin
  FInner.StartFirstMonth;
end;

end.
