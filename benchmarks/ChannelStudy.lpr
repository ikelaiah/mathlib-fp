program ChannelStudy;

{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}BaseUnix, Linux,{$endif}
  SysUtils, AlgebraLib.VectorKernels, BenchmarkAllocations;

var
  Data: TRealVector;
  Frequency: Int64;
  Sink: Double;

function Tick: Int64;
{$ifdef windows}
begin
  if not QueryPerformanceCounter(Result) then raise Exception.Create('QPC failed');
end;
{$else}
var
  T: TTimeSpec;
begin
  if clock_gettime(CLOCK_MONOTONIC, @T) <> 0 then raise Exception.Create('clock failed');
  Result := Int64(T.tv_sec) * 1000000000 + T.tv_nsec;
end;
{$endif}

{ A matched kernel on both paths isolates the cost of layout. The copy
  path gathers once per report and reuses that copy for all passes. }
function Report(Frames, Width, Passes: SizeInt; Gather: Boolean): Double;
var
  Samples: TRealVector;
  V: TRealVectorView;
  I: SizeInt;
begin
  if Gather then
  begin
    SetLength(Samples, Frames);
    for I := 0 to Frames - 1 do Samples[I] := Data[I * Width + Width - 1];
    V := TRealVectorView.Slice(Samples, 0, Frames, 1);
  end
  else
    V := TRealVectorView.Channel(Data, Width - 1, Width);
  Result := 0;
  for I := 1 to Passes do Result := Result + V.Sum;
end;

procedure Measure(Frames, Width, Passes: SizeInt);
var
  I, B, J, R, Path: Integer;
  Expected, Value: Double;
  T, Elapsed: Int64;
  Calls, Peak: array[0..1] of QWord;
  Reps: array[0..1] of Integer;
begin
  SetLength(Data, Frames * Width);
  for I := 0 to High(Data) do Data[I] := (I mod 127) - 63;
  Expected := 0;
  for I := 1 to Frames do Expected := Expected + Data[I * Width - 1];
  Expected := Expected * Passes;
  for Path := 0 to 1 do
  begin
    BeginAllocationCount(True);
    try
      Value := Report(Frames, Width, Passes, Path = 1);
    finally
      EndAllocationCount;
    end;
    Calls[Path] := AllocationCalls;
    Peak[Path] := PeakExtraBytes;
    if Value <> Expected then raise Exception.Create('channel sum mismatch');
    if (Path = 0) and ((Calls[Path] <> 0) or (Peak[Path] <> 0)) then
      raise Exception.Create('direct path allocated');
    if (Path = 1) and (Peak[Path] < QWord(Frames) * SizeOf(Double)) then
      raise Exception.Create('missing channel allocation');
    Reps[Path] := 1;
    repeat
      T := Tick;
      for R := 1 to Reps[Path] do Sink := Report(Frames, Width, Passes, Path = 1);
      if Tick - T >= Frequency div 50 then Break;
      Reps[Path] := Reps[Path] * 2;
    until False;
  end;
  for B := 0 to 5 do
    for J := 0 to 1 do
    begin
      Path := (B + J) mod 2;
      T := Tick;
      for R := 1 to Reps[Path] do Sink := Report(Frames, Width, Passes, Path = 1);
      Elapsed := Tick - T;
      if Sink <> Expected then raise Exception.Create('timed mismatch');
      WriteLn(Frames, ',', Width, ',', Passes, ',', Path, ',', B, ',',
        Calls[Path], ',', Peak[Path], ',', Reps[Path], ',', Elapsed, ',', Frequency);
    end;
end;

var
  Width: Integer;
begin
  {$ifdef windows}
  if not QueryPerformanceFrequency(Frequency) then raise Exception.Create('frequency');
  {$else}
  Frequency := 1000000000;
  {$endif}
  WriteLn('frames,width,passes,gather,batch,calls,peak,reps,ticks,hz');
  for Width in [2, 8, 32] do
  begin
    Measure(1024, Width, 1);
    Measure(262144, Width, 1);
    Measure(262144, Width, 8);
  end;
end.
