# ezrsurvey: Single-Line Helpers for Consumer Survey Analysis

Simplifies the day-to-day work of research and insights professionals
who analyse consumer and customer survey data but have limited coding
experience. Wraps common 'tidyverse' patterns into single-line functions
for the tasks these teams repeat constantly: loading and combining
survey exports, 'SPSS' and 'Stata' files included, turning questions
into percentages and summaries, recoding rating and Net Promoter scales,
deriving demographics such as age cohorts and regions, modelling the
drivers of satisfaction, checking sampling precision, selecting
illustrative open-text comments, and producing presentation-ready charts
and reports. A simulated consumer-survey dataset is included for
learning and examples. Weighting uses a weight column the survey ships
or rakes to target margins as in Deming and Stephan (1940)
[doi:10.1214/aoms/1177731829](https://doi.org/10.1214/aoms/1177731829)
and reports the design effect of Kish (1965, ISBN:978-0-471-10949-5);
driver models use the relative weights of Johnson (2000)
[doi:10.1207/S15327906MBR3501_1](https://doi.org/10.1207/S15327906MBR3501_1)
or the random forests of Breiman (2001)
[doi:10.1023/A:1010933404324](https://doi.org/10.1023/A%3A1010933404324)
; the Net Promoter Score follows Reichheld (2003)
<https://hbr.org/2003/12/the-one-number-you-need-to-grow>; and diverse
comments are chosen by maximal marginal relevance as in Carbonell and
Goldstein (1998)
[doi:10.1145/290941.291025](https://doi.org/10.1145/290941.291025) .

## See also

Useful links:

- <https://mashud37.github.io/ezr-research/ezr-survey/>

- <https://github.com/mashud37/ezr-research>

- Report bugs at <https://github.com/mashud37/ezr-research/issues>

## Author

**Maintainer**: Andreas Schellewald <aschellewald@acm.org>

Authors:

- Andreas Schellewald <aschellewald@acm.org>
