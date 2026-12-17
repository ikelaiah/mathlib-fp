unit TestSpectralPlans;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, Math, SyncObjs, fpcunit, testregistry,
  MathBase.SharedTypes, MathBase.Complex,
  AlgebraLib.DenseMatrices,
  EngineeringLib.Signal, EngineeringLib.DSP;

type
  TSpectralPlanTest = class(TTestCase)
  published
    procedure TestDCTFixtures;
    procedure TestDCTOracleAndRoundTrips;
    procedure TestDCTValidationAndReuse;
    procedure TestDCTWarmAllocations;
    procedure TestDCTBusyGuard;
    procedure TestWaveletFixtures;
    procedure TestWaveletFiltersAndMoments;
    procedure TestWaveletRoundTripsAndHaarParity;
    procedure TestWaveletValidationAndReuse;
    procedure TestWaveletBusyGuard;
    procedure TestFFTIndependentFixtureAndNormalizations;
    procedure TestSTFTIndependentFixtureAndEditedReconstruction;
    procedure TestFFTPreparedDestinationValidationAndReuse;
    procedure TestPreparedWarmCallsAllocateNothing;
    procedure TestFFTBusyGuardRejectsOverlap;
    procedure TestSTFTBusyGuardRejectsOverlap;
    procedure TestSTFTGeometryWindowsAndRoundTrip;
    procedure TestSTFTViewsSpectralEditsAndAtomicFailures;
    procedure TestSTFTShortSignalAndCoverageRejection;
  end;

implementation

{$I SpectralPlanFixtures.inc}
{$I WaveletDCTFixtures.inc}

var
  SavedMemoryManager: TMemoryManager;
  AllocationCounting: Boolean = False;
  CountedAllocationCalls: QWord = 0;

function CountedGetMem(Size: PtrUInt): Pointer;
begin
  if AllocationCounting then Inc(CountedAllocationCalls);
  Result := SavedMemoryManager.Getmem(Size);
end;

function CountedAllocMem(Size: PtrUInt): Pointer;
begin
  if AllocationCounting then Inc(CountedAllocationCalls);
  Result := SavedMemoryManager.AllocMem(Size);
end;

function CountedReAllocMem(var P: Pointer; Size: PtrUInt): Pointer;
begin
  if AllocationCounting then Inc(CountedAllocationCalls);
  Result := SavedMemoryManager.ReAllocMem(P, Size);
end;

procedure StartAllocationCounting;
var
  CountingManager: TMemoryManager;
begin
  GetMemoryManager(SavedMemoryManager);
  CountingManager := SavedMemoryManager;
  CountingManager.Getmem := @CountedGetMem;
  CountingManager.AllocMem := @CountedAllocMem;
  CountingManager.ReAllocMem := @CountedReAllocMem;
  CountedAllocationCalls := 0;
  SetMemoryManager(CountingManager);
  AllocationCounting := True;
end;

procedure StopAllocationCounting;
begin
  AllocationCounting := False;
  SetMemoryManager(SavedMemoryManager);
end;

type
  TFFTOverlapProbe = class(TThread)
  private
    FPlan: TFFTPlan;
    FInput, FDestination: TComplexArray;
    FStartGate: TEvent;
  public
    Completed: Boolean;
    BusyRejected: Boolean;
    constructor Create(const Plan: TFFTPlan; const Input,
      Destination: TComplexArray; const StartGate: TEvent);
  protected
    procedure Execute; override;
  end;

  TSTFTOverlapProbe = class(TThread)
  private
    FPlan: TSTFTPlan;
    FInput: TDoubleArray;
    FDestination: IDenseComplexMatrix;
    FStartGate: TEvent;
  public
    Completed: Boolean;
    BusyRejected: Boolean;
    constructor Create(const Plan: TSTFTPlan; const Input: TDoubleArray;
      const Destination: IDenseComplexMatrix; const StartGate: TEvent);
  protected
    procedure Execute; override;
  end;

constructor TFFTOverlapProbe.Create(const Plan: TFFTPlan;
  const Input, Destination: TComplexArray; const StartGate: TEvent);
begin
  FPlan := Plan;
  FInput := Input;
  FDestination := Destination;
  FStartGate := StartGate;
  Completed := False;
  BusyRejected := False;
  inherited Create(False);
  FreeOnTerminate := False;
end;

procedure TFFTOverlapProbe.Execute;
begin
  FStartGate.WaitFor(High(Cardinal));
  try
    FPlan.ExecuteInto(FInput, FDestination);
    Completed := True;
  except
    on EDSPError do BusyRejected := True;
  end;
end;

constructor TSTFTOverlapProbe.Create(const Plan: TSTFTPlan;
  const Input: TDoubleArray; const Destination: IDenseComplexMatrix;
  const StartGate: TEvent);
begin
  FPlan := Plan;
  FInput := Input;
  FDestination := Destination;
  FStartGate := StartGate;
  Completed := False;
  BusyRejected := False;
  inherited Create(False);
  FreeOnTerminate := False;
end;

procedure TSTFTOverlapProbe.Execute;
begin
  FStartGate.WaitFor(High(Cardinal));
  try
    FPlan.AnalyzeInto(FInput, FDestination);
    Completed := True;
  except
    on EDSPError do BusyRejected := True;
  end;
end;

procedure TSpectralPlanTest.TestFFTIndependentFixtureAndNormalizations;
const
  Lengths: array[0..9] of SizeInt =
    (1, 2, 3, 7, 8, 31, 64, 1009, 10007, 65536);
  Modes: array[0..3] of TFFTNormalization =
    (fnBackward, fnForward, fnUnitary, fnNone);
  Amplitudes: array[0..2] of Double = (1E-6, 1.0, 1E6);
var
  Plan: TFFTPlan;
  Input, Actual, Restored, ReferenceSpectrum: TComplexArray;
  I, J, K, N, WorkspaceLength, PatternIndex, ScaleIndex: SizeInt;
  ExpectedScale, Tolerance, Amplitude, MagnitudeScale,
    ErrorMagnitude: Double;
begin
  SetLength(Input, 7);
  for I := 0 to 6 do
    Input[I] := TComplex.Create(FFTFixture7InputRe[I], FFTFixture7InputIm[I]);
  Plan := TFFTPlan.Create(7);
  try
    Actual := Plan.Execute(Input, False, fnNone);
    for I := 0 to 6 do
    begin
      AssertEquals('7-point high-precision direct DFT real bin',
        FFTFixture7ForwardRe[I], Actual[I].Re, 5E-11);
      AssertEquals('7-point high-precision direct DFT imaginary bin',
        FFTFixture7ForwardIm[I], Actual[I].Im, 5E-11);
    end;
    SetLength(ReferenceSpectrum, 7);
    for I := 0 to 6 do
      ReferenceSpectrum[I] := TComplex.Create(
        FFTFixture7ForwardRe[I], FFTFixture7ForwardIm[I]);
    for I := 0 to High(Modes) do
    begin
      case Modes[I] of
        fnBackward, fnNone: ExpectedScale := 1.0;
        fnForward: ExpectedScale := 1.0 / Double(7);
        fnUnitary: ExpectedScale := 1.0 / Sqrt(Double(7));
      end;
      Actual := Plan.Execute(Input, False, Modes[I]);
      for K := 0 to 6 do
      begin
        AssertEquals('direct DFT forward normalization real bin',
          FFTFixture7ForwardRe[K] * ExpectedScale, Actual[K].Re, 5E-11);
        AssertEquals('direct DFT forward normalization imaginary bin',
          FFTFixture7ForwardIm[K] * ExpectedScale, Actual[K].Im, 5E-11);
      end;

      case Modes[I] of
        fnBackward: ExpectedScale := 1.0;
        fnForward, fnNone: ExpectedScale := 7.0;
        fnUnitary: ExpectedScale := Sqrt(Double(7));
      end;
      Restored := Plan.Execute(ReferenceSpectrum, True, Modes[I]);
      for K := 0 to 6 do
      begin
        AssertEquals('direct DFT inverse normalization real sample',
          TComplex.Create(FFTFixture7InputRe[K], FFTFixture7InputIm[K]).Re *
            ExpectedScale, Restored[K].Re, 5E-11);
        AssertEquals('direct DFT inverse normalization imaginary sample',
          TComplex.Create(FFTFixture7InputRe[K], FFTFixture7InputIm[K]).Im *
            ExpectedScale, Restored[K].Im, 5E-11);
      end;
    end;
    AssertEquals('Bluestein workspace uses next power of two', 16,
      Plan.WorkspaceElements);
  finally
    Plan.Free;
  end;

  for J := 0 to High(Lengths) do
  begin
    N := Lengths[J];
    SetLength(Input, N);
    for I := 0 to N - 1 do
      Input[I] := TComplex.Create(
        Sin(0.13 * I) + 0.25 * Cos(0.031 * I),
        Cos(0.17 * I) - 0.125 * Sin(0.019 * I));
    Plan := TFFTPlan.Create(N);
    try
      AssertEquals('fixed transform length', N, Plan.TransformLength);
      if (N and (N - 1)) = 0 then
      begin
        WorkspaceLength := N;
        AssertTrue('radix-2 retained payload stays under the specified ceiling',
          Plan.RetainedBytes <= 64 * N + 2 * SizeOf(SizeInt) * N);
      end
      else
      begin
        WorkspaceLength := 1;
        while WorkspaceLength < 2 * N - 1 do
          WorkspaceLength := WorkspaceLength shl 1;
        AssertEquals('Bluestein workspace geometry', WorkspaceLength,
          Plan.WorkspaceElements);
        AssertTrue('Bluestein retained payload stays under the specified ceiling',
          Plan.RetainedBytes <= 16 * (6 * WorkspaceLength + 4 * N) +
            SizeOf(SizeInt) * (WorkspaceLength + N));
      end;
      AssertEquals('workspace element diagnostic', WorkspaceLength,
        Plan.WorkspaceElements);

      for I := 0 to High(Modes) do
      begin
        Actual := Plan.Execute(Input, False, Modes[I]);
        Restored := Plan.Execute(Actual, True, Modes[I]);
        if Modes[I] = fnNone then
          ExpectedScale := N
        else
          ExpectedScale := 1.0;
        { Match the specified corpus budget: normalize the largest complex
          residual by max(1, the largest complex reference magnitude). }
        MagnitudeScale := 1.0;
        for K := 0 to High(Input) do
          MagnitudeScale := Max(MagnitudeScale,
            Sqrt(Sqr(Input[K].Re * ExpectedScale) +
              Sqr(Input[K].Im * ExpectedScale)));
        Tolerance := 5E-11 * MagnitudeScale;
        for K := 0 to High(Input) do
        begin
          ErrorMagnitude := Sqrt(
            Sqr(Restored[K].Re - Input[K].Re * ExpectedScale) +
            Sqr(Restored[K].Im - Input[K].Im * ExpectedScale));
          AssertTrue(Format(
            'FFT normalized round trip N=%d mode=%d sample=%d',
            [N, Ord(Modes[I]), K]), ErrorMagnitude <= Tolerance);
        end;
      end;

      { Include zero, impulse, and deterministic complex data at ordinary
        amplitudes, independently of the normalization sweep above. }
      for PatternIndex := 0 to 2 do
        for ScaleIndex := 0 to High(Amplitudes) do
        begin
          Amplitude := Amplitudes[ScaleIndex];
          for K := 0 to N - 1 do
          begin
            case PatternIndex of
              0: Input[K] := TComplex.Zero;
              1:
                if K = N div 2 then
                  Input[K] := TComplex.Create(Amplitude, -0.5 * Amplitude)
                else
                  Input[K] := TComplex.Zero;
              2:
                Input[K] := TComplex.Create(
                  Amplitude * ((K * 17 mod 23) - 11) / 11.0,
                  Amplitude * ((K * 13 mod 19) - 9) / 9.0);
            end;
          end;
          MagnitudeScale := 1.0;
          for K := 0 to N - 1 do
            MagnitudeScale := Max(MagnitudeScale,
              Sqrt(Sqr(Input[K].Re) + Sqr(Input[K].Im)));
          Actual := Plan.Execute(Input, False, fnBackward);
          Restored := Plan.Execute(Actual, True, fnBackward);
          for K := 0 to N - 1 do
          begin
            Tolerance := 5E-11 * MagnitudeScale;
            AssertEquals('zero/impulse/random real FFT property',
              Input[K].Re, Restored[K].Re, Tolerance);
            Tolerance := 5E-11 * MagnitudeScale;
            AssertEquals('zero/impulse/random imaginary FFT property',
              Input[K].Im, Restored[K].Im, Tolerance);
          end;
        end;
    finally
      Plan.Free;
    end;
  end;
end;

procedure TSpectralPlanTest.TestSTFTIndependentFixtureAndEditedReconstruction;
var
  Plan: TSTFTPlan;
  Input, Output: TDoubleArray;
  Spectrum: IDenseComplexMatrix;
  Frame, Bin, FlatIndex, I: SizeInt;
begin
  Input := TDoubleArray.Create(
    STFTFixture5Input[0], STFTFixture5Input[1], STFTFixture5Input[2],
    STFTFixture5Input[3], STFTFixture5Input[4]);
  Plan := TSTFTPlan.Create(5, 4, 2, wtRectangular);
  try
    Spectrum := Plan.Analyze(Input);
    AssertEquals('independent STFT frame count', 5, Spectrum.Rows);
    AssertEquals('independent STFT full spectrum length', 4, Spectrum.Cols);
    FlatIndex := 0;
    for Frame := 0 to Spectrum.Rows - 1 do
      for Bin := 0 to Spectrum.Cols - 1 do
      begin
        AssertEquals('direct-DFT STFT real frame bin',
          STFTFixture5SpectrumRe[FlatIndex], Spectrum[Frame, Bin].Re, 5E-13);
        AssertEquals('direct-DFT STFT imaginary frame bin',
          STFTFixture5SpectrumIm[FlatIndex], Spectrum[Frame, Bin].Im, 5E-13);
        Inc(FlatIndex);
      end;

    Spectrum[2, 1] := Spectrum[2, 1] + TComplex.Create(0.25, 0.125);
    Spectrum[2, 3] := Spectrum[2, 3] + TComplex.Create(0.25, -0.125);
    Output := Plan.Synthesize(Spectrum);
    for I := 0 to High(Output) do
      AssertEquals('independent inverse-DFT weighted overlap-add fixture',
        STFTFixture5EditedOutput[I], Output[I], 5E-13);
  finally
    Plan.Free;
  end;
end;

procedure TSpectralPlanTest.TestFFTPreparedDestinationValidationAndReuse;
var
  Plan: TFFTPlan;
  Input, Destination, Expected: TComplexArray;
  Failed: Boolean;
  I: SizeInt;
begin
  Input := TComplexArray.Create(
    TComplex.Create(1.0, -0.5), TComplex.Create(2.0, 3.0),
    TComplex.Create(-1.0, 0.25), TComplex.Create(0.5, 2.0));
  Plan := TFFTPlan.Create(4);
  try
    Expected := Plan.Execute(Input, False, fnNone);
    Destination := Input;
    Plan.ExecuteInto(Destination, Destination, False, fnNone);
    for I := 0 to 3 do
      AssertEquals('exact in-place alias matches allocating call',
        Expected[I].Re, Destination[I].Re, 1E-12);

    Destination := TComplexArray.Create(TComplex.Create(7, 8),
      TComplex.Create(9, 10), TComplex.Create(11, 12),
      TComplex.Create(13, 14));
    Failed := False;
    try
      Plan.ExecuteInto(TComplexArray.Create(TComplex.Create(1, 0)),
        Destination);
    except
      on EDSPError do Failed := True;
    end;
    AssertTrue('wrong input length raises EDSPError', Failed);
    AssertEquals('wrong length leaves destination unchanged', 7.0,
      Destination[0].Re, 0.0);

    Input[0].Re := NaN;
    Failed := False;
    try
      Plan.ExecuteInto(Input, Destination);
    except
      on EDSPError do Failed := True;
    end;
    AssertTrue('non-finite input raises EDSPError', Failed);
    AssertEquals('non-finite input leaves destination unchanged', 7.0,
      Destination[0].Re, 0.0);
    for I := 0 to High(Input) do
      Input[I] := TComplex.Create(MaxDouble, 0.0);
    Failed := False;
    try
      Plan.ExecuteInto(Input, Destination);
    except
      on EDSPError do Failed := True;
    end;
    AssertTrue('finite input with overflowing output raises EDSPError', Failed);
    AssertEquals('overflow leaves destination unchanged', 7.0,
      Destination[0].Re, 0.0);

    SetLength(Destination, 3);
    Failed := False;
    try
      Plan.ExecuteInto(Input, Destination);
    except
      on EDSPError do Failed := True;
    end;
    AssertTrue('wrong prepared destination length raises EDSPError', Failed);
    SetLength(Destination, 4);
    for I := 0 to High(Destination) do
      Destination[I] := TComplex.Create(7.0, 8.0);
    for I := 0 to High(Input) do
      Input[I] := TComplex.Create(I + 1, -I);
    Plan.ExecuteInto(Input, Destination);
    AssertTrue('plan remains reusable after an invalid call',
      Destination[0].IsFinite);
  finally
    Plan.Free;
  end;

  Failed := False;
  try
    Plan := TFFTPlan.Create(0);
    Plan.Free;
  except
    on EDSPError do Failed := True;
  end;
  AssertTrue('zero transform length is rejected', Failed);
end;

procedure TSpectralPlanTest.TestPreparedWarmCallsAllocateNothing;
var
  FFT: TFFTPlan;
  PrimeFFT: TFFTPlan;
  STFT: TSTFTPlan;
  Input, Output, PrimeInput, PrimeOutput: TComplexArray;
  Signal, Synthesized: TDoubleArray;
  Spectrum, Destination: IDenseComplexMatrix;
  I: SizeInt;
begin
  SetLength(Input, 64);
  for I := 0 to High(Input) do
    Input[I] := TComplex.Create(Sin(0.17 * I), Cos(0.11 * I));
  SetLength(Output, 64);
  FFT := TFFTPlan.Create(64);
  try
    FFT.ExecuteInto(Input, Output);
    StartAllocationCounting;
    try
      for I := 1 to 5 do
        FFT.ExecuteInto(Input, Output);
    finally
      StopAllocationCounting;
    end;
    AssertEquals('warm FFT Into performs no memory-manager allocations',
      QWord(0), CountedAllocationCalls);
  finally
    FFT.Free;
  end;

  SetLength(PrimeInput, 1009);
  for I := 0 to High(PrimeInput) do
    PrimeInput[I] := TComplex.Create(Sin(0.07 * I), Cos(0.03 * I));
  SetLength(PrimeOutput, Length(PrimeInput));
  PrimeFFT := TFFTPlan.Create(Length(PrimeInput));
  try
    PrimeFFT.ExecuteInto(PrimeInput, PrimeOutput);
    StartAllocationCounting;
    try
      PrimeFFT.ExecuteInto(PrimeInput, PrimeOutput);
    finally
      StopAllocationCounting;
    end;
    AssertEquals('warm Bluestein Into performs no memory-manager allocations',
      QWord(0), CountedAllocationCalls);
  finally
    PrimeFFT.Free;
  end;

  SetLength(Signal, 128);
  for I := 0 to High(Signal) do
    Signal[I] := Sin(0.09 * I) + 0.2 * Cos(0.23 * I);
  STFT := TSTFTPlan.Create(Length(Signal), 63, 21, wtRectangular);
  try
    Spectrum := STFT.Analyze(Signal);
    Destination := TDenseComplexMatrix.Zeros(STFT.FrameCount,
      STFT.FrameLength);
    SetLength(Synthesized, Length(Signal));
    STFT.AnalyzeInto(Signal, Destination);
    STFT.SynthesizeInto(Spectrum, Synthesized);
    StartAllocationCounting;
    try
      STFT.AnalyzeInto(Signal, Destination);
      STFT.SynthesizeInto(Spectrum, Synthesized);
    finally
      StopAllocationCounting;
    end;
    AssertEquals('warm STFT Into analysis and synthesis allocate nothing',
      QWord(0), CountedAllocationCalls);
  finally
    STFT.Free;
  end;
end;

procedure TSpectralPlanTest.TestFFTBusyGuardRejectsOverlap;
const
  N = 262144;
var
  Plan: TFFTPlan;
  Input, MainDestination, WorkerDestination: TComplexArray;
  StartGate: TEvent;
  Worker: TFFTOverlapProbe;
  I: SizeInt;
  MainCompleted, MainRejected: Boolean;
begin
  SetLength(Input, N);
  SetLength(MainDestination, N);
  SetLength(WorkerDestination, N);
  for I := 0 to N - 1 do
    Input[I] := TComplex.Create(1.0 / (I + 1), -0.25 / (I + 1));
  Plan := TFFTPlan.Create(N);
  StartGate := TEvent.Create(nil, True, False, '');
  try
    Worker := TFFTOverlapProbe.Create(Plan, Input, WorkerDestination,
      StartGate);
    try
      StartGate.SetEvent;
      MainCompleted := False;
      MainRejected := False;
      try
        Plan.ExecuteInto(Input, MainDestination);
        MainCompleted := True;
      except
        on EDSPError do MainRejected := True;
      end;
      Worker.WaitFor;
      AssertTrue('one overlapping call completes',
        MainCompleted xor Worker.Completed);
      AssertTrue('one overlapping call is rejected as busy',
        MainRejected xor Worker.BusyRejected);
    finally
      Worker.Free;
    end;
  finally
    StartGate.Free;
    Plan.Free;
  end;
end;

procedure TSpectralPlanTest.TestSTFTBusyGuardRejectsOverlap;
const
  SampleCount = 262144;
  FrameLength = 64;
  HopLength = 32;
var
  Plan: TSTFTPlan;
  Input: TDoubleArray;
  Destination: IDenseComplexMatrix;
  StartGate: TEvent;
  Worker: TSTFTOverlapProbe;
  I: SizeInt;
  MainCompleted, MainRejected: Boolean;
begin
  SetLength(Input, SampleCount);
  for I := 0 to High(Input) do
    Input[I] := 0.0;
  Plan := TSTFTPlan.Create(SampleCount, FrameLength, HopLength,
    wtRectangular);
  Destination := TDenseComplexMatrix.Zeros(Plan.FrameCount, FrameLength);
  StartGate := TEvent.Create(nil, True, False, '');
  try
    Worker := TSTFTOverlapProbe.Create(Plan, Input, Destination, StartGate);
    try
      StartGate.SetEvent;
      MainCompleted := False;
      MainRejected := False;
      try
        Plan.AnalyzeInto(Input, Destination);
        MainCompleted := True;
      except
        on EDSPError do MainRejected := True;
      end;
      Worker.WaitFor;
      AssertTrue('one overlapping STFT call completes',
        MainCompleted xor Worker.Completed);
      AssertTrue('one overlapping STFT call is rejected as busy',
        MainRejected xor Worker.BusyRejected);
    finally
      Worker.Free;
    end;
  finally
    StartGate.Free;
    Plan.Free;
  end;
end;

procedure TSpectralPlanTest.TestSTFTGeometryWindowsAndRoundTrip;
const
  FrameLengths: array[0..3] of SizeInt = (16, 63, 64, 257);
var
  Plan: TSTFTPlan;
  FFT: TFFTPlan;
  Input, Output: TDoubleArray;
  Spectrum: IDenseComplexMatrix;
  I, J, N, Hop, WindowIndex: SizeInt;
  WindowType: TWindowType;
  Bound: Int64;
begin
  SetLength(Input, 37);
  for I := 0 to High(Input) do
    Input[I] := Sin(0.19 * I) + 0.3 * Cos(0.31 * I);
  for WindowIndex := Ord(Low(TWindowType)) to Ord(High(TWindowType)) do
  begin
    WindowType := TWindowType(WindowIndex);
    Plan := TSTFTPlan.Create(Length(Input), 16, 5, WindowType);
    FFT := TFFTPlan.Create(16);
    try
      AssertEquals('sample count metadata', 37, Plan.SampleCount);
      AssertEquals('frame length metadata', 16, Plan.FrameLength);
      AssertEquals('hop metadata', 5, Plan.HopLength);
      AssertEquals('padded framing retains the final partial frame', 12,
        Plan.FrameCount);
      AssertEquals('left padding follows the fixed convention', 15,
        Plan.LeftPadding);
      AssertEquals('right padding covers the tail', 19, Plan.RightPadding);
      Spectrum := Plan.Analyze(Input);
      AssertEquals('spectrum frame rows', 12, Spectrum.Rows);
      AssertEquals('full complex spectrum columns', 16, Spectrum.Cols);
      Output := Plan.Synthesize(Spectrum);
      for I := 0 to High(Input) do
        AssertEquals('STFT reconstructs every original sample', Input[I],
          Output[I], 5E-11 * Max(1.0, Abs(Input[I])));
      Bound := FFT.RetainedBytes + 16 * Plan.FrameCount * Plan.FrameLength +
        8 * (2 * (16 + (Plan.FrameCount - 1) * Plan.HopLength) +
          3 * Plan.FrameLength + Plan.SampleCount);
      AssertTrue('STFT retained payload stays under the published ceiling',
        Plan.RetainedBytes <= Bound);
    finally
      FFT.Free;
      Plan.Free;
    end;
  end;

  { Exercise the specified odd, even, and larger frame geometries with
    impulses at both endpoints so padding and trimming stay visible. }
  SetLength(Input, 73);
  for I := 0 to High(Input) do Input[I] := 0.0;
  Input[0] := 1.0;
  Input[High(Input)] := -0.75;
  for J := 0 to High(FrameLengths) do
  begin
    N := FrameLengths[J];
    Hop := N div 3;
    Plan := TSTFTPlan.Create(Length(Input), N, Hop, wtRectangular);
    try
      Spectrum := Plan.Analyze(Input);
      Output := Plan.Synthesize(Spectrum);
      AssertEquals('boundary impulse geometry preserves sample count',
        Length(Input), Length(Output));
      for I := 0 to High(Input) do
        AssertEquals('first and last impulses survive padded STFT', Input[I],
          Output[I], 5E-11);
    finally
      Plan.Free;
    end;
  end;
end;

procedure TSpectralPlanTest.TestSTFTViewsSpectralEditsAndAtomicFailures;
var
  Plan: TSTFTPlan;
  Input, Destination: TDoubleArray;
  Spectrum, Edited, Backing, View: IDenseComplexMatrix;
  I, J: SizeInt;
  Failed: Boolean;
begin
  SetLength(Input, 37);
  for I := 0 to High(Input) do
    Input[I] := Sin(0.19 * I) + 0.3 * Cos(0.31 * I);
  Plan := TSTFTPlan.Create(Length(Input), 16, 5, wtHann);
  try
    Spectrum := Plan.Analyze(Input);
    Backing := TDenseComplexMatrix.Zeros(Plan.FrameCount + 2,
      Plan.FrameLength + 2);
    View := Backing.View(1, 1, Plan.FrameCount, Plan.FrameLength);
    Plan.AnalyzeInto(Input, View);
    AssertEquals('view element matches allocated analysis',
      Spectrum[4, 7].Re, View[4, 7].Re, 1E-12);
    AssertEquals('view leaves preceding outer element unchanged',
      0.0, Backing[0, 0].Re, 0.0);
    AssertEquals('view leaves trailing outer element unchanged',
      0.0, Backing[Plan.FrameCount + 1, Plan.FrameLength + 1].Re, 0.0);

    SetLength(Destination, Length(Input));
    for I := 0 to High(Destination) do Destination[I] := -987.0;
    Edited := Spectrum.Clone;
    Edited[0, 2] := Edited[0, 2] + TComplex.Create(0.25, 0.125);
    Edited[0, 14] := Edited[0, 14] + TComplex.Create(0.25, -0.125);
    Plan.SynthesizeInto(Edited, Destination);
    AssertTrue('conjugate-pair edits produce a finite reconstructed signal',
      (not IsNan(Destination[0])) and (not IsInfinite(Destination[0])) and
      (not IsNan(Destination[High(Destination)])) and
      (not IsInfinite(Destination[High(Destination)])));

    Edited := Spectrum.Clone;
    Edited[0, 1] := Edited[0, 1] + TComplex.Create(0.5, 0.0);
    for I := 0 to High(Destination) do Destination[I] := -987.0;
    Failed := False;
    try
      Plan.SynthesizeInto(Edited, Destination);
    except
      on EDSPError do Failed := True;
    end;
    AssertTrue('broken conjugate-pair spectrum raises EDSPError', Failed);
    for I := 0 to High(Destination) do
      AssertEquals('rejected spectrum leaves destination unchanged', -987.0,
        Destination[I], 0.0);

    Edited := Spectrum.Clone;
    Edited[0, 0] := TComplex.Create(Edited[0, 0].Re, NaN);
    Failed := False;
    try
      Plan.SynthesizeInto(Edited, Destination);
    except
      on EDSPError do Failed := True;
    end;
    AssertTrue('non-finite spectrum raises EDSPError', Failed);
    AssertEquals('non-finite spectrum leaves destination unchanged', -987.0,
      Destination[0], 0.0);

    Edited := Spectrum.Clone;
    Edited[0, 0] := TComplex.Create(Edited[0, 0].Re, 0.0);
    Plan.SynthesizeInto(Edited, Destination);
    for I := 0 to High(Input) do
      AssertEquals('plan recovers after rejected spectra', Input[I],
        Destination[I], 5E-11 * Max(1.0, Abs(Input[I])));

    for J := 0 to High(Input) do Destination[J] := 33.0;
    Input[3] := NaN;
    Failed := False;
    try
      Plan.AnalyzeInto(Input, View);
    except
      on EDSPError do Failed := True;
    end;
    AssertTrue('non-finite analysis input raises EDSPError', Failed);
    AssertEquals('failed analysis leaves the matrix view unchanged',
      Spectrum[4, 7].Re, View[4, 7].Re, 1E-12);
  finally
    Plan.Free;
  end;
end;

procedure TSpectralPlanTest.TestSTFTShortSignalAndCoverageRejection;
var
  Plan: TSTFTPlan;
  Input, Output: TDoubleArray;
  Spectrum: IDenseComplexMatrix;
  Failed: Boolean;
  I: SizeInt;
begin
  Input := TDoubleArray.Create(2.5);
  Plan := TSTFTPlan.Create(1, 8, 4, wtRectangular);
  try
    Spectrum := Plan.Analyze(Input);
    Output := Plan.Synthesize(Spectrum);
    AssertEquals('one-sample input is retained through padded framing', 2.5,
      Output[0], 1E-12);
  finally
    Plan.Free;
  end;

  Failed := False;
  try
    Plan := TSTFTPlan.Create(37, 16, 16, wtHann);
    Plan.Free;
  except
    on EDSPError do Failed := True;
  end;
  AssertTrue('uncovered Hann boundary is rejected at construction', Failed);

  for I := 0 to 1 do
  begin
    Failed := False;
    try
    Plan := TSTFTPlan.Create(37, 16, 0, wtHann);
      Plan.Free;
    except
      on EDSPError do Failed := True;
    end;
    AssertTrue('invalid sample geometry is rejected', Failed);
  end;
end;

function CheckRelativeVector(const Context: string; const Expected, Actual: array of Double;
  const Tolerance: Double): Double;
var
  I: SizeInt;
  Error, Energy: Double;
begin
  TAssert.AssertEquals(Context, Length(Expected), Length(Actual));
  Error := 0;
  Energy := 0;
  for I := 0 to High(Expected) do
  begin
    Error := Error + Sqr(Actual[I] - Expected[I]);
    Energy := Energy + Sqr(Expected[I]);
  end;
  TAssert.AssertTrue(Context, Error <= Sqr(Tolerance) * Energy);
  if Energy = 0 then Result := 0 else Result := Sqrt(Error / Energy);
end;

procedure CheckDCTVector(const Context: string; const Expected, Actual: array of Double);
begin
  CheckRelativeVector(Context, Expected, Actual, 1E-12);
end;

procedure TSpectralPlanTest.TestDCTFixtures;
  procedure Check(const Samples, IIOrtho, IIIOrtho, IINone, IIINone: array of Double);
  var
    Plan: TDCTPlan;
    X: TDoubleArray;
    LabelText: string;
  begin
    SetLength(X, Length(Samples));
    Move(Samples[0], X[0], Length(X) * SizeOf(Double));
    LabelText := ' N=' + IntToStr(Length(X));
    Plan := TDCTPlan.Create(Length(X));
    try
      CheckDCTVector('II ortho' + LabelText, IIOrtho, Plan.Execute(X, dkII));
      CheckDCTVector('III ortho' + LabelText, IIIOrtho, Plan.Execute(X, dkIII));
      CheckDCTVector('II none' + LabelText, IINone, Plan.Execute(X, dkII, dnNone));
      CheckDCTVector('III none' + LabelText, IIINone, Plan.Execute(X, dkIII, dnNone));
    finally
      Plan.Free;
    end;
  end;
begin
  Check(DCTFixture1Input, DCTFixture1IIOrtho, DCTFixture1IIIOrtho,
    DCTFixture1IINone, DCTFixture1IIINone);
  Check(DCTFixture2Input, DCTFixture2IIOrtho, DCTFixture2IIIOrtho,
    DCTFixture2IINone, DCTFixture2IIINone);
  Check(DCTFixture3Input, DCTFixture3IIOrtho, DCTFixture3IIIOrtho,
    DCTFixture3IINone, DCTFixture3IIINone);
  Check(DCTFixture7Input, DCTFixture7IIOrtho, DCTFixture7IIIOrtho,
    DCTFixture7IINone, DCTFixture7IIINone);
  Check(DCTFixture8Input, DCTFixture8IIOrtho, DCTFixture8IIIOrtho,
    DCTFixture8IINone, DCTFixture8IIINone);
  Check(DCTFixture31Input, DCTFixture31IIOrtho, DCTFixture31IIIOrtho,
    DCTFixture31IINone, DCTFixture31IIINone);
  Check(DCTFixture64Input, DCTFixture64IIOrtho, DCTFixture64IIIOrtho,
    DCTFixture64IINone, DCTFixture64IIINone);
  Check(DCTFixture97Input, DCTFixture97IIOrtho, DCTFixture97IIIOrtho,
    DCTFixture97IINone, DCTFixture97IIINone);
  Check(DCTFixture1009Input, DCTFixture1009IIOrtho, DCTFixture1009IIIOrtho,
    DCTFixture1009IINone, DCTFixture1009IIINone);
end;

function DirectDCT(const X, Cosines: TDoubleArray; Kind: TDCTKind;
  Norm: TDCTNormalization): TDoubleArray;
var
  N, K, J, Index: SizeInt;
  DC, AC, Weight: Double;
begin
  N := Length(X);
  Result := nil;
  SetLength(Result, N);
  if Norm = dnOrthonormal then
  begin
    DC := 1.0 / Sqrt(Double(N));
    AC := Sqrt(2.0 / Double(N));
  end
  else
  begin
    if Kind = dkII then DC := 2.0 else DC := 1.0;
    AC := 2.0;
  end;
  for K := 0 to N - 1 do
  begin
    if K = 0 then Weight := DC else Weight := AC;
    for J := 0 to N - 1 do
    begin
      Index := (K * (2 * J + 1)) mod (4 * N);
      if Kind = dkII then
        Result[K] := Result[K] + Weight * X[J] * Cosines[Index]
      else
        Result[J] := Result[J] + Weight * X[K] * Cosines[Index];
    end;
  end;
end;

procedure TSpectralPlanTest.TestDCTOracleAndRoundTrips;
const
  Sizes: array[0..9] of SizeInt = (1, 2, 3, 7, 8, 31, 64, 97, 1009, 65536);
var
  N, I, Pattern: Integer;
  OldSeed: Cardinal;
  Plan: TDCTPlan;
  FFT: TFFTPlan;
  X, Y, Cosines: TDoubleArray;
  Norm: TDCTNormalization;
  Kind: TDCTKind;
  EX, EY: Double;
  MaxDirect, MaxRoundTrip: Double;
  Context: string;
begin
  MaxDirect := 0;
  MaxRoundTrip := 0;
  OldSeed := RandSeed;
  try
    RandSeed := 218;
    for N in Sizes do
    begin
      SetLength(X, N);
      if N <= 1009 then
      begin
        SetLength(Cosines, 4 * N);
        for I := 0 to High(Cosines) do
          Cosines[I] := Cos(Pi * I / (2 * N));
      end;
      Plan := TDCTPlan.Create(N);
      try
        AssertEquals('length', N, Plan.TransformLength);
        FFT := TFFTPlan.Create(N);
        try
          AssertTrue('storage ceiling', Plan.RetainedBytes <= FFT.RetainedBytes + 32*N);
        finally
          FFT.Free;
        end;
        for Pattern := 0 to 4 do
        begin
          Context := Format(' N=%d pattern=%d', [N, Pattern]);
          for I := 0 to N - 1 do
            case Pattern of
              0: X[I] := 0;
              1: X[I] := Ord(I = N - 1) * 1E-6;
              2: X[I] := -3.0;
              3: X[I] := Sqr((I + 1) / N);
              4: X[I] := (2 * Random - 1) * 1E6;
            end;
          for Norm := Low(TDCTNormalization) to High(TDCTNormalization) do
          begin
            if N <= 1009 then
              for Kind := Low(TDCTKind) to High(TDCTKind) do
                MaxDirect := Max(MaxDirect, CheckRelativeVector('direct' + Context,
                  DirectDCT(X, Cosines, Kind, Norm), Plan.Execute(X, Kind, Norm), 1E-12));
            Y := Copy(X);
            Plan.ExecuteInto(Y, Y, dkII, Norm);
            if Norm = dnOrthonormal then
            begin
              EX := 0;
              EY := 0;
              for I := 0 to N - 1 do
              begin
                EX := EX + Sqr(X[I]);
                EY := EY + Sqr(Y[I]);
              end;
              AssertTrue('energy' + Context, Abs(EX - EY) <= 1E-12 * EX);
            end;
            Plan.ExecuteInto(Y, Y, dkIII, Norm);
            if Norm = dnNone then
              for I := 0 to N - 1 do
                Y[I] := Y[I] / (2 * N);
            MaxRoundTrip := Max(MaxRoundTrip,
              CheckRelativeVector('round trip' + Context, X, Y, 1E-12));
          end;
        end;
      finally
        Plan.Free;
      end;
    end;
    WriteLn('Spectral maxima DCT direct=', MaxDirect, ' roundtrip=', MaxRoundTrip);
  finally
    RandSeed := OldSeed;
  end;
end;

procedure TSpectralPlanTest.TestDCTValidationAndReuse;
var
  Plan: TDCTPlan;
  X, Y: TDoubleArray;
  BadKind: TDCTKind;
  BadNorm: TDCTNormalization;

  procedure RejectLength(N: SizeInt);
  begin
    try
      TDCTPlan.Create(N).Free;
      Fail('accepted invalid length');
    except
      on EDSPError do ;
    end;
  end;

  procedure Reject(Kind: TDCTKind; Norm: TDCTNormalization);
  var
    Saved: TDoubleArray;
    I: Integer;
  begin
    Saved := Copy(Y);
    try
      Plan.ExecuteInto(X, Y, Kind, Norm);
      Fail('accepted invalid call');
    except
      on EDSPError do ;
    end;
    AssertEquals('destination length', Length(Saved), Length(Y));
    for I := 0 to High(Y) do
      AssertEquals('destination unchanged', Saved[I], Y[I], 0.0);
  end;

begin
  RejectLength(0);
  RejectLength(-1);
  RejectLength(High(SizeInt));
  Plan := TDCTPlan.Create(2);
  try
    X := TDoubleArray.Create(1);
    Y := TDoubleArray.Create(7, 8);
    Reject(dkII, dnNone);
    X := TDoubleArray.Create(1, 2);
    SetLength(Y, 1);
    Reject(dkIII, dnOrthonormal);
    SetLength(Y, 2);
    FillChar(BadKind, SizeOf(BadKind), 3);
    FillChar(BadNorm, SizeOf(BadNorm), 3);
    Reject(BadKind, dnNone);
    Reject(dkII, BadNorm);
    X[1] := NaN;
    Reject(dkII, dnNone);
    X[1] := Infinity;
    Reject(dkIII, dnNone);
    X[1] := MaxDouble;
    X[0] := MaxDouble;
    Reject(dkIII, dnNone);
    X[0] := 0;
    Reject(dkII, dnNone);
    X[1] := 3;
    Plan.ExecuteInto(X, Y, dkII, dnNone);
    AssertEquals('reused DC', 6.0, Y[0], 1E-14);
  finally
    Plan.Free;
  end;
end;

procedure TSpectralPlanTest.TestDCTWarmAllocations;
var
  N: Integer;
  Plan: TDCTPlan;
  X: TDoubleArray;
begin
  for N in [64, 97] do
  begin
    SetLength(X, N);
    X[0] := 1;
    Plan := TDCTPlan.Create(N);
    try
      Plan.ExecuteInto(X, X, dkII);
      StartAllocationCounting;
      try
        Plan.ExecuteInto(X, X, dkIII);
        Plan.ExecuteInto(X, X, dkII, dnNone);
        Plan.ExecuteInto(X, X, dkIII, dnNone);
        Plan.ExecuteInto(X, X, dkII);
      finally
        StopAllocationCounting;
      end;
      AssertEquals('warm DCT allocations', QWord(0), CountedAllocationCalls);
    finally
      Plan.Free;
    end;
  end;
end;

type
  TDCTOverlapProbe = class(TThread)
    Plan: TDCTPlan;
    Data: TDoubleArray;
    Rejected: Boolean;
    procedure Execute; override;
  end;

procedure TDCTOverlapProbe.Execute;
begin
  try
    Plan.ExecuteInto(Data, Data, dkIII);
  except
    on E: EDSPError do Rejected := Pos('already executing', E.Message) > 0;
  end;
end;

procedure TSpectralPlanTest.TestDCTBusyGuard;
const
  N = 131072;
var
  Plan: TDCTPlan;
  Worker: TDCTOverlapProbe;
  X: TDoubleArray;
  Attempt: Integer;
  Rejected: Boolean;
begin
  SetLength(X, N);
  Plan := TDCTPlan.Create(N);
  try
    Rejected := False;
    for Attempt := 1 to 4 do
    begin
      Worker := TDCTOverlapProbe.Create(True);
      try
        Worker.Plan := Plan;
        SetLength(Worker.Data, N);
        Worker.Start;
        try
          Plan.ExecuteInto(X, X, dkII);
        except
          on E: EDSPError do Rejected := Pos('already executing', E.Message) > 0;
        end;
        Worker.WaitFor;
        AssertTrue('worker exception', Worker.FatalException = nil);
        Rejected := Rejected xor Worker.Rejected;
        if Rejected then Break;
      finally
        Worker.Free;
      end;
    end;
    AssertTrue('overlapping DCT rejected', Rejected);
    Plan.ExecuteInto(X, X, dkII);
  finally
    Plan.Free;
  end;
end;

procedure CheckWaveletVector(const Context: string; const Expected, Actual: array of Double);
begin
  CheckRelativeVector(Context, Expected, Actual, 1E-13);
end;

procedure TSpectralPlanTest.TestWaveletFixtures;
  procedure Check(Family: TWaveletFamily; Depth: Integer;
    const Samples, Analysis, Synthesis: array of Double);
  var
    Plan: TWaveletPlan;
    X: TDoubleArray;
    Context: string;
  begin
    SetLength(X, Length(Samples));
    Move(Samples[0], X[0], Length(X) * SizeOf(Double));
    Context := Format(' family=%d N=%d L=%d', [Ord(Family), Length(X), Depth]);
    Plan := TWaveletPlan.Create(Length(X), Family, Depth);
    try
      CheckWaveletVector('analysis' + Context, Analysis, Plan.Analyze(X));
      CheckWaveletVector('synthesis' + Context, Synthesis, Plan.Synthesize(X));
    finally
      Plan.Free;
    end;
  end;
begin
  Check(wfHaar, 1, WaveletFixture2Input,
    HaarFixture2L1Analysis, HaarFixture2L1Synthesis);
  Check(wfDb2, 1, WaveletFixture2Input,
    Db2Fixture2L1Analysis, Db2Fixture2L1Synthesis);
  Check(wfDb4, 1, WaveletFixture2Input,
    Db4Fixture2L1Analysis, Db4Fixture2L1Synthesis);
  Check(wfDb8, 1, WaveletFixture2Input,
    Db8Fixture2L1Analysis, Db8Fixture2L1Synthesis);
  Check(wfHaar, 1, WaveletFixture4Input,
    HaarFixture4L1Analysis, HaarFixture4L1Synthesis);
  Check(wfHaar, 2, WaveletFixture4Input,
    HaarFixture4L2Analysis, HaarFixture4L2Synthesis);
  Check(wfDb2, 1, WaveletFixture4Input,
    Db2Fixture4L1Analysis, Db2Fixture4L1Synthesis);
  Check(wfDb2, 2, WaveletFixture4Input,
    Db2Fixture4L2Analysis, Db2Fixture4L2Synthesis);
  Check(wfDb4, 1, WaveletFixture4Input,
    Db4Fixture4L1Analysis, Db4Fixture4L1Synthesis);
  Check(wfDb4, 2, WaveletFixture4Input,
    Db4Fixture4L2Analysis, Db4Fixture4L2Synthesis);
  Check(wfDb8, 1, WaveletFixture4Input,
    Db8Fixture4L1Analysis, Db8Fixture4L1Synthesis);
  Check(wfDb8, 2, WaveletFixture4Input,
    Db8Fixture4L2Analysis, Db8Fixture4L2Synthesis);
  Check(wfHaar, 1, WaveletFixture8Input,
    HaarFixture8L1Analysis, HaarFixture8L1Synthesis);
  Check(wfHaar, 3, WaveletFixture8Input,
    HaarFixture8L3Analysis, HaarFixture8L3Synthesis);
  Check(wfDb2, 1, WaveletFixture8Input,
    Db2Fixture8L1Analysis, Db2Fixture8L1Synthesis);
  Check(wfDb2, 3, WaveletFixture8Input,
    Db2Fixture8L3Analysis, Db2Fixture8L3Synthesis);
  Check(wfDb4, 1, WaveletFixture8Input,
    Db4Fixture8L1Analysis, Db4Fixture8L1Synthesis);
  Check(wfDb4, 3, WaveletFixture8Input,
    Db4Fixture8L3Analysis, Db4Fixture8L3Synthesis);
  Check(wfDb8, 1, WaveletFixture8Input,
    Db8Fixture8L1Analysis, Db8Fixture8L1Synthesis);
  Check(wfDb8, 3, WaveletFixture8Input,
    Db8Fixture8L3Analysis, Db8Fixture8L3Synthesis);
  Check(wfHaar, 1, WaveletFixture48Input,
    HaarFixture48L1Analysis, HaarFixture48L1Synthesis);
  Check(wfHaar, 4, WaveletFixture48Input,
    HaarFixture48L4Analysis, HaarFixture48L4Synthesis);
  Check(wfDb2, 1, WaveletFixture48Input,
    Db2Fixture48L1Analysis, Db2Fixture48L1Synthesis);
  Check(wfDb2, 4, WaveletFixture48Input,
    Db2Fixture48L4Analysis, Db2Fixture48L4Synthesis);
  Check(wfDb4, 1, WaveletFixture48Input,
    Db4Fixture48L1Analysis, Db4Fixture48L1Synthesis);
  Check(wfDb4, 4, WaveletFixture48Input,
    Db4Fixture48L4Analysis, Db4Fixture48L4Synthesis);
  Check(wfDb8, 1, WaveletFixture48Input,
    Db8Fixture48L1Analysis, Db8Fixture48L1Synthesis);
  Check(wfDb8, 4, WaveletFixture48Input,
    Db8Fixture48L4Analysis, Db8Fixture48L4Synthesis);
  Check(wfHaar, 1, WaveletFixture96Input,
    HaarFixture96L1Analysis, HaarFixture96L1Synthesis);
  Check(wfHaar, 5, WaveletFixture96Input,
    HaarFixture96L5Analysis, HaarFixture96L5Synthesis);
  Check(wfDb2, 1, WaveletFixture96Input,
    Db2Fixture96L1Analysis, Db2Fixture96L1Synthesis);
  Check(wfDb2, 5, WaveletFixture96Input,
    Db2Fixture96L5Analysis, Db2Fixture96L5Synthesis);
  Check(wfDb4, 1, WaveletFixture96Input,
    Db4Fixture96L1Analysis, Db4Fixture96L1Synthesis);
  Check(wfDb4, 5, WaveletFixture96Input,
    Db4Fixture96L5Analysis, Db4Fixture96L5Synthesis);
  Check(wfDb8, 1, WaveletFixture96Input,
    Db8Fixture96L1Analysis, Db8Fixture96L1Synthesis);
  Check(wfDb8, 5, WaveletFixture96Input,
    Db8Fixture96L5Analysis, Db8Fixture96L5Synthesis);
  Check(wfHaar, 1, WaveletFixture1024Input,
    HaarFixture1024L1Analysis, HaarFixture1024L1Synthesis);
  Check(wfHaar, 10, WaveletFixture1024Input,
    HaarFixture1024L10Analysis, HaarFixture1024L10Synthesis);
  Check(wfDb2, 1, WaveletFixture1024Input,
    Db2Fixture1024L1Analysis, Db2Fixture1024L1Synthesis);
  Check(wfDb2, 10, WaveletFixture1024Input,
    Db2Fixture1024L10Analysis, Db2Fixture1024L10Synthesis);
  Check(wfDb4, 1, WaveletFixture1024Input,
    Db4Fixture1024L1Analysis, Db4Fixture1024L1Synthesis);
  Check(wfDb4, 10, WaveletFixture1024Input,
    Db4Fixture1024L10Analysis, Db4Fixture1024L10Synthesis);
  Check(wfDb8, 1, WaveletFixture1024Input,
    Db8Fixture1024L1Analysis, Db8Fixture1024L1Synthesis);
  Check(wfDb8, 10, WaveletFixture1024Input,
    Db8Fixture1024L10Analysis, Db8Fixture1024L10Synthesis);
end;

procedure TSpectralPlanTest.TestWaveletFiltersAndMoments;
  procedure Check(Family: TWaveletFamily; const H, G: array of Double);
  const
    N = 128;
  var
    Plan: TWaveletPlan;
    X, Y: TDoubleArray;
    J, Degree: Integer;
  begin
    Plan := TWaveletPlan.Create(N, Family, 1);
    try
      SetLength(X, N);
      { A unit approximation or detail coefficient isolates one synthesis row. }
      X[0] := 1;
      Y := Plan.Synthesize(X);
      for J := 0 to High(H) do AssertEquals('low tap', H[J], Y[J], 0.0);
      X[0] := 0;
      X[N div 2] := 1;
      Y := Plan.Synthesize(X);
      for J := 0 to High(G) do AssertEquals('high tap', G[J], Y[J], 0.0);
      for Degree := 0 to Length(H) div 2 - 1 do
      begin
        for J := 0 to N - 1 do X[J] := IntPower((J + 1) / N, Degree);
        Y := Plan.Analyze(X);
        for J := 0 to (N - Length(H)) div 2 do
          AssertEquals('interior detail', 0.0, Y[N div 2 + J], 1E-13);
      end;
    finally
      Plan.Free;
    end;
  end;
begin
  Check(wfHaar, HaarFixtureLow, HaarFixtureHigh);
  Check(wfDb2, Db2FixtureLow, Db2FixtureHigh);
  Check(wfDb4, Db4FixtureLow, Db4FixtureHigh);
  Check(wfDb8, Db8FixtureLow, Db8FixtureHigh);
end;

procedure TSpectralPlanTest.TestWaveletRoundTripsAndHaarParity;
const
  Sizes: array[0..6] of Integer = (2, 4, 8, 48, 96, 1024, 65536);
  MaxDepth: array[0..6] of Integer = (1, 2, 3, 4, 5, 10, 16);
  FilterSize: array[TWaveletFamily] of Integer = (2, 4, 8, 16);
var
  Plan: TWaveletPlan;
  Family: TWaveletFamily;
  X, Y: TDoubleArray;
  I, J, N, Depth, Pattern: Integer;
  OldSeed: Cardinal;
  EX, EY: Extended;
  MaxRoundTrip, MaxEnergy: Double;
  Context: string;
begin
  MaxRoundTrip := 0;
  MaxEnergy := 0;
  OldSeed := RandSeed;
  try
    RandSeed := 218;
    for I := 0 to High(Sizes) do
    begin
      N := Sizes[I];
      AssertEquals('maximum levels', MaxDepth[I], TWaveletPlan.MaximumLevels(N));
      SetLength(X, N);
      for Family := Low(TWaveletFamily) to High(TWaveletFamily) do
        for Depth := 1 to MaxDepth[I] do
        begin
          if (Depth <> 1) and (Depth <> MaxDepth[I]) and (Depth <> 3) then Continue;
          Plan := TWaveletPlan.Create(N, Family, Depth);
          try
            AssertEquals('sample count', N, Plan.SampleCount);
            AssertTrue('family', Family = Plan.Family);
            AssertEquals('levels', Depth, Plan.Levels);
            AssertEquals('approximation', N shr Depth, Plan.ApproximationCount);
            for J := 1 to Depth do
            begin
              AssertEquals('offset', N shr J, Plan.DetailOffset(J));
              AssertEquals('count', N shr J, Plan.DetailCount(J));
            end;
            AssertTrue('storage', Plan.RetainedBytes <= 16*N + 16*FilterSize[Family]);
            for Pattern := 0 to 4 do
            begin
              Context := Format(' family=%d N=%d L=%d pattern=%d',
                [Ord(Family), N, Depth, Pattern]);
              for J := 0 to N - 1 do
                case Pattern of
                  0: X[J] := 0;
                  1: X[J] := Ord(J = N - 1) * 1E-6;
                  2: X[J] := -3;
                  3: X[J] := Sqr((J + 1) / N);
                  4: X[J] := (2 * Random - 1) * 1E6;
                end;
              Y := Copy(X);
              Plan.AnalyzeInto(Y, Y);
              EX := 0;
              EY := 0;
              for J := 0 to N - 1 do
              begin
                EX := EX + Sqr(X[J]);
                EY := EY + Sqr(Y[J]);
              end;
              AssertTrue('energy' + Context, Abs(Sqrt(EX) - Sqrt(EY)) <= 1E-13 * Sqrt(EX));
              if EX > 0 then
                MaxEnergy := Max(MaxEnergy, Double(Abs(Sqrt(EX) - Sqrt(EY)) / Sqrt(EX)));
              if (Family = wfHaar) and (Plan.ApproximationCount = 1) then
              begin
                CheckWaveletVector('Haar forward' + Context, TDSPKit.HaarTransform(X, False), Y);
                CheckWaveletVector('Haar inverse' + Context, TDSPKit.HaarTransform(X, True),
                  Plan.Synthesize(X));
              end;
              Plan.SynthesizeInto(Y, Y);
              MaxRoundTrip := Max(MaxRoundTrip,
                CheckRelativeVector('round trip' + Context, X, Y, 1E-13));
            end;
            StartAllocationCounting;
            try
              Plan.AnalyzeInto(X, Y);
              Plan.SynthesizeInto(Y, Y);
            finally
              StopAllocationCounting;
            end;
            AssertEquals('warm wavelet allocations', QWord(0), CountedAllocationCalls);
          finally
            Plan.Free;
          end;
        end;
    end;
    WriteLn('Spectral maxima wavelet roundtrip=', MaxRoundTrip, ' energy=', MaxEnergy);
  finally
    RandSeed := OldSeed;
  end;
end;

procedure TSpectralPlanTest.TestWaveletValidationAndReuse;
var
  Plan: TWaveletPlan;
  BadFamily: TWaveletFamily;
  X, Y: TDoubleArray;

  procedure RejectPlan(N, Depth: SizeInt; Family: TWaveletFamily);
  begin
    try
      TWaveletPlan.Create(N, Family, Depth).Free;
      Fail('accepted invalid wavelet plan');
    except
      on EDSPError do ;
    end;
  end;

  procedure RejectBoth;
  var
    Saved: TDoubleArray;
    Inverse: Boolean;
    I: Integer;
  begin
    Saved := Copy(Y);
    for Inverse := False to True do
    begin
      try
        if Inverse then Plan.SynthesizeInto(X, Y)
        else Plan.AnalyzeInto(X, Y);
        Fail('accepted invalid wavelet call');
      except
        on EDSPError do ;
      end;
      AssertEquals('unchanged length', Length(Saved), Length(Y));
      for I := 0 to High(Y) do
        AssertEquals('unchanged destination', Saved[I], Y[I], 0.0);
    end;
  end;

begin
  AssertEquals('odd length', 0, TWaveletPlan.MaximumLevels(3));
  try
    TWaveletPlan.MaximumLevels(0);
    Fail('zero sample count');
  except
    on EDSPError do ;
  end;
  RejectPlan(-2, 1, wfHaar);
  RejectPlan(1, 1, wfHaar);
  RejectPlan(3, 1, wfDb4);
  RejectPlan(48, 0, wfDb2);
  RejectPlan(48, 5, wfDb8);
  RejectPlan(High(SizeInt) - 1, 1, wfDb8);
  FillChar(BadFamily, SizeOf(BadFamily), 9);
  RejectPlan(2, 1, BadFamily);
  Plan := TWaveletPlan.Create(2, wfHaar, 1);
  try
    try
      Plan.DetailCount(0);
      Fail('zero detail level');
    except
      on EDSPError do ;
    end;
    try
      Plan.DetailOffset(2);
      Fail('excess detail level');
    except
      on EDSPError do ;
    end;
    X := TDoubleArray.Create(1);
    Y := TDoubleArray.Create(7, 8);
    RejectBoth;
    X := TDoubleArray.Create(1, 2);
    SetLength(Y, 1);
    RejectBoth;
    Y := TDoubleArray.Create(7, 8);
    X[0] := NaN;
    RejectBoth;
    X[0] := Infinity;
    RejectBoth;
    X[0] := MaxDouble;
    X[1] := MaxDouble;
    RejectBoth;
    X := TDoubleArray.Create(3, -1);
    Plan.AnalyzeInto(X, Y);
    Plan.SynthesizeInto(Y, Y);
    CheckWaveletVector('reused after errors', X, Y);
  finally
    Plan.Free;
  end;
end;

type
  TWaveletOverlapProbe = class(TThread)
    Plan: TWaveletPlan;
    Data: TDoubleArray;
    Rejected: Boolean;
    procedure Execute; override;
  end;

procedure TWaveletOverlapProbe.Execute;
begin
  try
    Plan.SynthesizeInto(Data, Data);
  except
    on E: EDSPError do
      if Pos('already executing', E.Message) > 0 then Rejected := True
      else raise;
  end;
end;

procedure TSpectralPlanTest.TestWaveletBusyGuard;
const
  N = 262144;
var
  Plan: TWaveletPlan;
  Worker: TWaveletOverlapProbe;
  X: TDoubleArray;
  Attempt: Integer;
  Rejected: Boolean;
begin
  SetLength(X, N);
  Plan := TWaveletPlan.Create(N, wfDb8, 18);
  try
    Rejected := False;
    for Attempt := 1 to 4 do
    begin
      Worker := TWaveletOverlapProbe.Create(True);
      try
        Worker.Plan := Plan;
        SetLength(Worker.Data, N);
        Worker.Start;
        try
          Plan.AnalyzeInto(X, X);
        except
          on E: EDSPError do
            if Pos('already executing', E.Message) > 0 then Rejected := True
            else raise;
        end;
        Worker.WaitFor;
        AssertTrue('worker exception', Worker.FatalException = nil);
        Rejected := Rejected xor Worker.Rejected;
        if Rejected then Break;
      finally
        Worker.Free;
      end;
    end;
    AssertTrue('overlapping wavelet call rejected', Rejected);
    Plan.AnalyzeInto(X, X);
  finally
    Plan.Free;
  end;
end;

initialization
  RegisterTest(TSpectralPlanTest);

end.
