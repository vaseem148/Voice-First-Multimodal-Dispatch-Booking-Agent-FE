/// Phones say nothing about their network here: a request that fails tells it soon enough.
void Function() listenToNetwork(void Function({required bool online}) told) => () {};
