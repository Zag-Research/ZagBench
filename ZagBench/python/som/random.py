# ZagBench: adapted from Are We Fast Yet (MIT licence, header below). Sizes from the
# ZagBench Smalltalk class; library calls replaced where marked 'ZagBench'.
class Random:
    def __init__(self):
        self._seed = 74755

    def next(self):
        self._seed = ((self._seed * 1309) + 13849) & 65535

        return self._seed
