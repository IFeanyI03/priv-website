// Minimal Edge runtime surface for the local, offline TypeScript check.
declare namespace Deno {
    namespace env { function get(name: string): string | undefined }
    function serve(handler: (request: Request) => Response | Promise<Response>): void;
}
