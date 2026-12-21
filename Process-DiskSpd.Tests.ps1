Describe 'Process-DiskSpd latency output paths' {
    BeforeAll {
        $processor = Join-Path $PSScriptRoot 'Process-DiskSpd.ps1'
        $resultXml = @'
<Results>
  <System>
    <ComputerName>testhost</ComputerName>
  </System>
  <Profile>
    <TimeSpans>
      <TimeSpan>
        <DisableAffinity>false</DisableAffinity>
        <Targets>
          <Target>
            <StrideSize>4096</StrideSize>
            <WriteRatio>0</WriteRatio>
            <RequestCount>1</RequestCount>
            <BlockSize>4096</BlockSize>
          </Target>
        </Targets>
      </TimeSpan>
    </TimeSpans>
  </Profile>
  <TimeSpan>
    <TestTimeSeconds>10</TestTimeSeconds>
    <ThreadCount>1</ThreadCount>
    <Thread>
      <Target>
        <Path>test.dat</Path>
        <ReadCount>100</ReadCount>
        <WriteCount>0</WriteCount>
        <ReadBytes>409600</ReadBytes>
        <WriteBytes>0</WriteBytes>
      </Target>
    </Thread>
    <Iops>
      <ReadIopsStdDev>0</ReadIopsStdDev>
      <WriteIopsStdDev>0</WriteIopsStdDev>
    </Iops>
    <Latency>
      <AverageReadMilliseconds>1</AverageReadMilliseconds>
      <AverageWriteMilliseconds>0</AverageWriteMilliseconds>
      <Bucket>
        <Percentile>50</Percentile>
        <ReadMilliseconds>1</ReadMilliseconds>
        <WriteMilliseconds>0</WriteMilliseconds>
      </Bucket>
    </Latency>
    <CpuUtilization>
      <Average>
        <UsagePercent>10</UsagePercent>
        <KernelPercent>5</KernelPercent>
      </Average>
      <CPU>
        <UsagePercent>10</UsagePercent>
        <KernelPercent>5</KernelPercent>
      </CPU>
    </CpuUtilization>
  </TimeSpan>
</Results>
'@
    }

    It 'Preserves the directory and basename for <Name>' -TestCases @(
        @{ Name = 'ordinary filename'; Directory = 'ordinary'; File = 'run.xml'; Expected = 'run.lat.tsv' }
        @{ Name = 'XML suffix in directory'; Directory = 'results.xml'; File = 'run.xml'; Expected = 'run.lat.tsv' }
        @{ Name = 'multiple XML suffixes'; Directory = 'multiple'; File = 'run.xml.backup.xml'; Expected = 'run.xml.backup.lat.tsv' }
        @{ Name = 'xml without a preceding dot'; Directory = 'unescaped'; File = 'axml.xml'; Expected = 'axml.lat.tsv' }
    ) {
        param($Name, $Directory, $File, $Expected)

        $inputDirectory = Join-Path $TestDrive $Directory
        New-Item -ItemType Directory -Path $inputDirectory | Out-Null
        Set-Content -LiteralPath (Join-Path $inputDirectory $File) -Value $resultXml
        $summary = Join-Path $inputDirectory 'summary.tsv'

        $ErrorActionPreference = 'Stop'
        # Match Windows PowerShell on platforms where the sort alias is absent.
        if (-not (Get-Alias -Name sort -ErrorAction SilentlyContinue)) {
            Set-Alias sort Sort-Object
        }
        & $processor -xmlresultpath $inputDirectory -outfile $summary

        $latencyFiles = @(Get-ChildItem -LiteralPath $inputDirectory -Filter '*.lat.tsv')
        $latencyFiles.Count | Should -Be 1
        $latencyFiles[0].Name | Should -Be $Expected
        Get-Content -LiteralPath $latencyFiles[0].FullName | Should -Be "50`t1`t0"
        $rows = @(Import-Csv -LiteralPath $summary -Delimiter "`t")
        $rows.Count | Should -Be 1
        $rows[0].ReadIOPS | Should -Be 10
    }
}
