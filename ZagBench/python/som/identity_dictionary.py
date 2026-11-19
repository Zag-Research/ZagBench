# ZagBench: adapted from Are We Fast Yet (MIT licence, header below). Sizes from the
# ZagBench Smalltalk class; library calls replaced where marked 'ZagBench'.
from som.dictionary import Entry, Dictionary


class _IdEntry(Entry):
    def match(self, hash_, key):
        return self.hash == hash_ and self.key is key


class IdentityDictionary(Dictionary):
    def _new_entry(self, key, value, hash_):
        return _IdEntry(hash_, key, value, None)
