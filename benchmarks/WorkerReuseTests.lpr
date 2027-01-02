program WorkerReuseTests;

{ Exercise the existing parallel tests with a team on the test runner's
  thread. Independent caller threads retain the ordinary library path. }
{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef unix}cthreads,{$endif}
  SysUtils, ConsoleTestRunner, TestParallelMultiply, WorkerStudyTeam;

var
  Runner: TTestRunner;
begin
  ActiveTeam := TStudyTeam.Create(8);
  try
    Runner := TTestRunner.Create(nil);
    try
      Runner.Initialize;
      Runner.Run;
    finally
      Runner.Free;
    end;
    if ActiveTeam.Dispatches = 0 then
      raise Exception.Create('Test runner did not use the retained workers');
    WriteLn('Completed team dispatches: ', ActiveTeam.Dispatches);
  finally
    FreeAndNil(ActiveTeam);
  end;
end.
