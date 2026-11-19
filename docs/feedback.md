# Proposal feedback

> Looks pretty good, but don't use async; figure out how to use the spark
> system to implement the task management, etc. For example, if you evaluate
> something like `and (mylist `using` parList rseq)` and one of the early
> elements of the list evaluates to false, the system should garbage-collect
> unevaluated later elements of the list by the time it gets around to trying
> to evaluate them.
