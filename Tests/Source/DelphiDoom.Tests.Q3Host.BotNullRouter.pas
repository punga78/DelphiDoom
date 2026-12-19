{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the routing of an AAS      }
{  that is not initialized yet: every answer is "nothing"                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.BotNullRouter;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.MathCore.Types, DelphiDoom.Aas.Types, DelphiDoom.Aas.Route.Types,
  DelphiDoom.Aas.Route.Intf, DelphiDoom.Q3Host.Bot.NullRouter;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3BotNullRouter = class
  strict private
    FRouter: IAasRouter;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure NonDovrebbeTrovareNessunPercorso;
    [Test]
    procedure DovrebbeDareTempiEPossibilitaDiRaggiungimentoZero;
    [Test]
    procedure LaPrevisioneDelPercorsoDovrebbeFinireNellAreaDellObiettivo;
    [Test]
    procedure LaPrevisioneDovrebbeRiuscireSoloSeSiParteDallObiettivo;
    [Test]
    procedure NonDovrebbeAbilitareNeCambiareNulla;
    [Test]
    procedure DovrebbeDareUnaRaggiungibilitaVuota;
    [Test]
    procedure NonDovrebbeTrovareAreeDoveNascondersiNeObiettiviAlternativi;
    [Test]
    procedure NonDovrebbeAvereCacheNeAggiornamenti;
  end;

implementation

procedure TTestQ3BotNullRouter.Setup;
begin
  FRouter := TQ3BotNullRouter.Create;
end;

procedure TTestQ3BotNullRouter.NonDovrebbeTrovareNessunPercorso;
var
  LTime, LReach: Integer;
begin
  LTime := 77;
  LReach := 88;
  Assert.IsFalse(FRouter.AreaRouteToGoalArea(1, nil, 2, 0, LTime, LReach));
end;

procedure TTestQ3BotNullRouter.DovrebbeDareTempiEPossibilitaDiRaggiungimentoZero;
var
  LStart, LEnd: TVec3;
begin
  LStart := Default(TVec3);
  LEnd := Default(TVec3);
  Assert.AreEqual(0, FRouter.AreaTravelTimeToGoalArea(1, nil, 2, 0));
  Assert.AreEqual(0, FRouter.AreaReachabilityToGoalArea(1, nil, 2, 0));
  Assert.AreEqual(0, FRouter.AreaTravelTime(1, LStart, LEnd));
  Assert.AreEqual(0, FRouter.AreaContentsTravelFlags(1));
  Assert.AreEqual(0, FRouter.TravelFlagForType(3));
  Assert.AreEqual(0, FRouter.NextAreaReachability(1, 2));
  Assert.AreEqual(0, FRouter.NextModelReachability(1, 2));
end;

procedure TTestQ3BotNullRouter.LaPrevisioneDelPercorsoDovrebbeFinireNellAreaDellObiettivo;
var
  LRoute: TAasPredictRoute;
  LOrigin: TVec3;
begin
  LRoute := Default(TAasPredictRoute);
  LRoute.StopEvent := 5;
  LRoute.Time := 9;
  LOrigin := Default(TVec3);
  LOrigin[0] := 10;
  LOrigin[1] := 20;
  LOrigin[2] := 30;
  FRouter.PredictRoute(LRoute, 1, LOrigin, 4, 0, 100, 100, 0, 0, 0, 0);
  Assert.AreEqual(0, LRoute.StopEvent);
  Assert.AreEqual(4, LRoute.EndArea);
  Assert.AreEqual(0, LRoute.EndContents);
  Assert.AreEqual(0, LRoute.EndTravelFlags);
  Assert.AreEqual(0, LRoute.Time);
  Assert.AreEqual<Single>(20, LRoute.EndPos[1]);
end;

procedure TTestQ3BotNullRouter.LaPrevisioneDovrebbeRiuscireSoloSeSiParteDallObiettivo;
var
  LRoute: TAasPredictRoute;
  LOrigin: TVec3;
begin
  LRoute := Default(TAasPredictRoute);
  LOrigin := Default(TVec3);
  Assert.IsTrue(FRouter.PredictRoute(LRoute, 4, LOrigin, 4, 0, 1, 1, 0, 0, 0, 0));
  Assert.IsFalse(FRouter.PredictRoute(LRoute, 3, LOrigin, 4, 0, 1, 1, 0, 0, 0, 0));
end;

procedure TTestQ3BotNullRouter.NonDovrebbeAbilitareNeCambiareNulla;
begin
  Assert.AreEqual(0, FRouter.EnableRoutingArea(5, 1));
  Assert.AreEqual(0, FRouter.EnableRoutingArea(5, 0));
end;

procedure TTestQ3BotNullRouter.DovrebbeDareUnaRaggiungibilitaVuota;
var
  LReach: TAasReachability;
begin
  LReach := Default(TAasReachability);
  LReach.AreaNum := 12;
  LReach.TravelTime := 34;
  FRouter.ReachabilityFromNum(1, LReach);
  Assert.AreEqual(0, Integer(LReach.AreaNum));
  Assert.AreEqual(0, Integer(LReach.TravelTime));
end;

procedure TTestQ3BotNullRouter.NonDovrebbeTrovareAreeDoveNascondersiNeObiettiviAlternativi;
var
  LOrigin, LEnemy, LGoal: TVec3;
  LGoals: TArray<TAasAltRouteGoal>;
begin
  LOrigin := Default(TVec3);
  LEnemy := Default(TVec3);
  LGoal := Default(TVec3);
  SetLength(LGoals, 2);
  Assert.AreEqual(0, FRouter.NearestHideArea(1, LOrigin, 2, 3, LEnemy, 4, 0));
  Assert.AreEqual(0, FRouter.AlternativeRouteGoals(LOrigin, 1, LGoal, 2, 0, LGoals, 2, 0));
  Assert.AreEqual<Integer>(2, Length(LGoals), 'the goals are not touched');
end;

procedure TTestQ3BotNullRouter.NonDovrebbeAvereCacheNeAggiornamenti;
var
  LAreaCaches, LPortalCaches, LMemory, LAreaUpdates, LPortalUpdates: Integer;
begin
  LAreaCaches := 1;
  LPortalCaches := 2;
  LMemory := 3;
  FRouter.CacheStatistics(LAreaCaches, LPortalCaches, LMemory);
  Assert.AreEqual(0, LAreaCaches + LPortalCaches + LMemory);
  LAreaUpdates := 4;
  LPortalUpdates := 5;
  FRouter.UpdateCounts(LAreaUpdates, LPortalUpdates);
  Assert.AreEqual(0, LAreaUpdates + LPortalUpdates);
end;

end.
