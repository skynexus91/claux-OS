#include <stdio.h>

int main(void)
{
    FILE *marker = fopen("claux-smoke-result.txt", "w");
    if (marker == NULL)
        return 2;
    if (fputs("CLAUX_WINDOWS_SMOKE_OK\n", marker) == EOF || fclose(marker) != 0)
        return 3;
    return 0;
}
